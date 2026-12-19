import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/api_envelopes.dart';
import '../../../shared/widgets/widgets.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../domain/return_models.dart';

abstract class ReturnsRepository {
  Future<PaginatedListData<ProductReturnSummary>> listReturns({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  });
}

class ApiReturnsRepository implements ReturnsRepository {
  ApiReturnsRepository({required this.apiClient});
  final ApiClient apiClient;

  @override
  Future<PaginatedListData<ProductReturnSummary>> listReturns({
    int page = 1,
    int perPage = 20,
    String? search,
    int? storeId,
    String? cursor,
  }) {
    final cleanSearch = search?.trim();
    final cleanCursor = cursor?.trim();
    return apiClient.request<PaginatedListData<ProductReturnSummary>>(
      '/returns',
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
          throw const FormatException('Missing SuccessEnvelope for /returns.');
        }
        return SuccessEnvelope.fromJson<PaginatedListData<ProductReturnSummary>>(
          Map<String, dynamic>.from(raw),
          (data) => PaginatedListData.fromJson<ProductReturnSummary>(
            Map<String, dynamic>.from(data! as Map),
            ProductReturnSummary.fromJson,
            requestedPage: page,
            requestedPerPage: perPage,
          ),
        ).data;
      },
    );
  }
}

final returnsRepositoryProvider = Provider<ReturnsRepository>((ref) {
  return ApiReturnsRepository(apiClient: ref.watch(apiClientProvider));
});

class ReturnsDirectoryState {
  const ReturnsDirectoryState({
    this.items = const <ProductReturnSummary>[],
    this.pagination,
    this.nextCursor,
    this.searchQuery = '',
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.error,
    this.isForbidden = false,
  });

  final List<ProductReturnSummary> items;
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

  ReturnsDirectoryState copyWith({
    List<ProductReturnSummary>? items,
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
      ReturnsDirectoryState(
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

class ReturnsDirectoryController extends Notifier<ReturnsDirectoryState> {
  int _requestEpoch = 0;

  @override
  ReturnsDirectoryState build() {
    ref.watch(
      authControllerProvider.select(
        (s) => (
          isAuthenticated: s.isAuthenticated,
          activeStoreId: s.context?.activeStoreId,
          userId: s.context?.user['id'],
          businessId: s.context?.business['id'],
        ),
      ),
    );
    _requestEpoch++;
    return const ReturnsDirectoryState();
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

    state = state.copyWith(
      searchQuery: search,
      isLoading: !append,
      isLoadingMore: append,
      clearError: true,
      isForbidden: false,
    );

    try {
      final result = await ref.read(returnsRepositoryProvider).listReturns(
            page: page,
            search: search,
            storeId: auth.context?.activeStoreId,
            cursor: cursor,
          );
      if (_requestEpoch != epoch) return;
      state = state.copyWith(
        items: append
            ? <ProductReturnSummary>[...state.items, ...result.items]
            : result.items,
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
        items: append ? state.items : const <ProductReturnSummary>[],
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
          message: 'Unable to load product returns right now.',
          code: 'returns_load_failed',
        ),
      );
    }
  }
}

final returnsDirectoryProvider =
    NotifierProvider<ReturnsDirectoryController, ReturnsDirectoryState>(
  ReturnsDirectoryController.new,
);

/// Native read-only Product Returns directory (`GET /api/v1/returns`).
class ReturnsDirectoryScreen extends ConsumerStatefulWidget {
  const ReturnsDirectoryScreen({super.key});

  @override
  ConsumerState<ReturnsDirectoryScreen> createState() =>
      _ReturnsDirectoryScreenState();
}

class _ReturnsDirectoryScreenState
    extends ConsumerState<ReturnsDirectoryScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(returnsDirectoryProvider).searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(returnsDirectoryProvider.notifier).loadInitial();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(returnsDirectoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Product Returns')),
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
                          .read(returnsDirectoryProvider.notifier)
                          .search(_searchController.text),
                      decoration: const InputDecoration(
                        hintText: 'Search customer, product, or ref...',
                        prefixIcon: Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Search returns',
                    onPressed: state.isLoading
                        ? null
                        : () => ref
                            .read(returnsDirectoryProvider.notifier)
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

  Widget _buildBody(BuildContext context, ReturnsDirectoryState state) {
    if (state.isLoading && state.items.isEmpty) {
      return const EwLoadingIndicator(message: 'Loading returns...');
    }
    if (state.isForbidden && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Returns Access Restricted',
        message: state.error?.message ?? 'No permission to view returns.',
        icon: Icons.lock_outline_rounded,
        onRetry: () => ref.read(returnsDirectoryProvider.notifier).refresh(),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return EwErrorStateView(
        title: 'Unable to Load Returns',
        message: state.error!.message,
        onRetry: () => ref.read(returnsDirectoryProvider.notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return EwEmptyStateView(
        title: 'No Returns Found',
        message: 'Product return records for this store will appear here.',
        icon: Icons.assignment_return_outlined,
        actionLabel: 'Refresh',
        onAction: () => ref.read(returnsDirectoryProvider.notifier).refresh(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(returnsDirectoryProvider.notifier).refresh(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: state.items.length + (state.canLoadMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index >= state.items.length) {
            return Center(
              child: EwSecondaryButton(
                label: 'Load more returns',
                onPressed: () =>
                    ref.read(returnsDirectoryProvider.notifier).loadNextPage(),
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
                  item.productName ?? 'Returned Product',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (item.customerName != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.customerName!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (item.reason != null) ...[
                  const SizedBox(height: 4),
                  Text(item.reason!, style: const TextStyle(fontSize: 12)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
