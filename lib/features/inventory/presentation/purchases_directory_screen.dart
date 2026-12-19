import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/api_envelopes.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/purchase_models.dart';

abstract class PurchasesRepository {
  Future<PaginatedListData<PurchaseSummary>> listPurchases({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  });
}

class ApiPurchasesRepository implements PurchasesRepository {
  ApiPurchasesRepository({required this.apiClient});
  final ApiClient apiClient;

  @override
  Future<PaginatedListData<PurchaseSummary>> listPurchases({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) {
    final cleanSearch = search?.trim();
    final cleanCursor = cursor?.trim();
    return apiClient.request<PaginatedListData<PurchaseSummary>>(
      '/purchases',
      method: 'GET',
      queryParameters: <String, dynamic>{
        if (cleanCursor != null && cleanCursor.isNotEmpty)
          'cursor': cleanCursor
        else
          'page': page,
        'per_page': perPage,
        if (cleanSearch != null && cleanSearch.isNotEmpty)
          'search': cleanSearch,
        'store_id': ?storeId,
      },
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException('Missing SuccessEnvelope for /purchases.');
        }
        return SuccessEnvelope.fromJson<PaginatedListData<PurchaseSummary>>(
          Map<String, dynamic>.from(raw),
          (data) => PaginatedListData.fromJson<PurchaseSummary>(
            Map<String, dynamic>.from(data! as Map),
            PurchaseSummary.fromJson,
            requestedPage: page,
            requestedPerPage: perPage,
          ),
        ).data;
      },
    );
  }
}

final purchasesRepositoryProvider = Provider<PurchasesRepository>((ref) {
  return ApiPurchasesRepository(apiClient: ref.watch(apiClientProvider));
});

class PurchasesDirectoryState {
  const PurchasesDirectoryState({
    this.items = const <PurchaseSummary>[],
    this.pagination,
    this.nextCursor,
    this.searchQuery = '',
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.error,
    this.isForbidden = false,
  });

  final List<PurchaseSummary> items;
  final PaginationMeta? pagination;
  final String? nextCursor;
  final String searchQuery;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasLoaded;
  final AppException? error;
  final bool isForbidden;

  bool get canLoadMore =>
      !isLoading &&
      !isLoadingMore &&
      ((nextCursor != null && nextCursor!.isNotEmpty) ||
          (pagination != null && pagination!.page < pagination!.totalPages));

  PurchasesDirectoryState copyWith({
    List<PurchaseSummary>? items,
    PaginationMeta? pagination,
    bool clearPagination = false,
    String? nextCursor,
    bool clearNextCursor = false,
    String? searchQuery,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasLoaded,
    AppException? error,
    bool clearError = false,
    bool? isForbidden,
  }) =>
      PurchasesDirectoryState(
        items: items ?? this.items,
        pagination: clearPagination ? null : (pagination ?? this.pagination),
        nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
        searchQuery: searchQuery ?? this.searchQuery,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        hasLoaded: hasLoaded ?? this.hasLoaded,
        error: clearError ? null : (error ?? this.error),
        isForbidden: isForbidden ?? this.isForbidden,
      );
}

class PurchasesDirectoryController extends Notifier<PurchasesDirectoryState> {
  int _requestEpoch = 0;

  @override
  PurchasesDirectoryState build() {
    ref.watch(
      authControllerProvider.select(
        (s) => (
          isAuthenticated: s.isAuthenticated,
          activeStoreId: s.context?.activeStoreId,
          role: s.role,
          userId: s.context?.user['id'],
          businessId: s.context?.business['id'],
        ),
      ),
    );
    _requestEpoch++;
    return const PurchasesDirectoryState();
  }

  Future<void> loadInitial() async {
    if (state.isLoading || state.hasLoaded) return;
    await _fetchPage(page: 1, search: state.searchQuery, append: false);
  }

  Future<void> refresh() =>
      _fetchPage(page: 1, search: state.searchQuery, append: false);

  Future<void> search(String q) =>
      _fetchPage(page: 1, search: q.trim(), append: false);

  Future<void> loadNextPage() async {
    if (!state.canLoadMore) return;
    await _fetchPage(
      page: (state.pagination?.page ?? 1) + 1,
      search: state.searchQuery,
      cursor: state.nextCursor,
      append: true,
    );
  }

  Future<void> _fetchPage({
    required int page,
    required String search,
    required bool append,
    String? cursor,
  }) async {
    final auth = ref.read(authControllerProvider);
    if (!auth.isAuthenticated) return;
    final epoch = ++_requestEpoch;
    final isCashier = auth.role == FoundationUserRole.cashier;

    state = state.copyWith(
      searchQuery: search,
      isLoading: !append,
      isLoadingMore: append,
      clearError: true,
      isForbidden: false,
    );

    try {
      final result = await ref.read(purchasesRepositoryProvider).listPurchases(
            page: page,
            search: search,
            storeId: auth.context?.activeStoreId,
            cursor: cursor,
          );
      if (_requestEpoch != epoch) return;
      final sanitized = isCashier
          ? result.items.map((e) => e.redactedForCashier()).toList(growable: false)
          : result.items;
      state = state.copyWith(
        items: append ? <PurchaseSummary>[...state.items, ...sanitized] : sanitized,
        pagination: result.pagination,
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        isLoading: false,
        isLoadingMore: false,
        hasLoaded: true,
      );
    } on ForbiddenException catch (error) {
      if (_requestEpoch != epoch) return;
      state = state.copyWith(
        items: append ? state.items : const <PurchaseSummary>[],
        clearPagination: !append,
        clearNextCursor: !append,
        isLoading: false,
        isLoadingMore: false,
        hasLoaded: true,
        error: error,
        isForbidden: true,
      );
    } on AppException catch (error) {
      if (_requestEpoch != epoch) return;
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        hasLoaded: true,
        error: error,
      );
    } catch (_) {
      if (_requestEpoch != epoch) return;
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        hasLoaded: true,
        error: const ServerException(
          message: 'Unable to load purchases right now.',
          code: 'purchases_load_failed',
        ),
      );
    }
  }
}

final purchasesDirectoryProvider =
    NotifierProvider<PurchasesDirectoryController, PurchasesDirectoryState>(
  PurchasesDirectoryController.new,
);

/// Native read-only Purchases directory (`GET /api/v1/purchases`).
class PurchasesDirectoryScreen extends ConsumerStatefulWidget {
  const PurchasesDirectoryScreen({super.key});

  @override
  ConsumerState<PurchasesDirectoryScreen> createState() =>
      _PurchasesDirectoryScreenState();
}

class _PurchasesDirectoryScreenState
    extends ConsumerState<PurchasesDirectoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(purchasesDirectoryProvider).searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(purchasesDirectoryProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(purchasesDirectoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Purchases')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onSubmitted: (_) => ref
                          .read(purchasesDirectoryProvider.notifier)
                          .search(_searchController.text),
                      decoration: const InputDecoration(
                        hintText: 'Search supplier or purchase ref...',
                        prefixIcon: Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Search purchases',
                    onPressed: state.isLoading
                        ? null
                        : () => ref
                            .read(purchasesDirectoryProvider.notifier)
                            .search(_searchController.text),
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, PurchasesDirectoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const EwLoadingIndicator(message: 'Loading purchases...');
    }
    if (state.isForbidden && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Purchases Access Restricted',
        message: state.error?.message ?? 'No permission to view purchases.',
        icon: Icons.lock_outline_rounded,
        onRetry: () => ref.read(purchasesDirectoryProvider.notifier).refresh(),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Unable to Load Purchases',
        message: state.error!.message,
        onRetry: () => ref.read(purchasesDirectoryProvider.notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return EwEmptyStateView(
        title: 'No Purchases Found',
        message: 'Supplier purchase records for this store will appear here.',
        icon: Icons.shopping_bag_outlined,
        actionLabel: 'Refresh',
        onAction: () => ref.read(purchasesDirectoryProvider.notifier).refresh(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(purchasesDirectoryProvider.notifier).refresh(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: state.items.length + (state.canLoadMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= state.items.length) {
            return Center(
              child: EwSecondaryButton(
                label: 'Load more purchases',
                onPressed: () =>
                    ref.read(purchasesDirectoryProvider.notifier).loadNextPage(),
              ),
            );
          }
          final item = state.items[index];
          return EwCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.supplierName ?? 'Supplier Purchase',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 12,
                  children: [
                    if (item.reference != null)
                      Text('Ref: ${item.reference}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                    if (item.totalAmount != null)
                      Text('TZS ${item.totalAmount!.toStringAsFixed(0)}',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryNavy,
                              fontWeight: FontWeight.w600)),
                    if (item.status != null)
                      Text(item.status!.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.info)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
