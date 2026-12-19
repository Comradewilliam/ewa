import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/models/api_envelopes.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../data/inventory_repository.dart';
import '../domain/inventory_models.dart';

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return ApiInventoryRepository(
    apiClient: ref.watch(apiClientProvider),
  );
});

/// Immutable UI state for the Stock Products catalog.
class StockProductsState {
  const StockProductsState({
    this.items = const <StockProductSummary>[],
    this.pagination,
    this.nextCursor,
    this.searchQuery = '',
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.error,
    this.isForbidden = false,
  });

  final List<StockProductSummary> items;
  final PaginationMeta? pagination;
  final String? nextCursor;
  final String searchQuery;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasLoaded;
  final AppException? error;
  final bool isForbidden;

  bool get canLoadMore {
    if (isLoading || isLoadingMore) return false;
    if (nextCursor != null && nextCursor!.trim().isNotEmpty) return true;
    return pagination != null && pagination!.page < pagination!.totalPages;
  }

  StockProductsState copyWith({
    List<StockProductSummary>? items,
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
  }) {
    return StockProductsState(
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
}

/// Manages searchable, paginated `GET /stock/products` state scoped to
/// [authControllerProvider], enforcing recursive Cashier cost redaction and
/// non-logout `403` handling.
class StockProductsController extends Notifier<StockProductsState> {
  static const int defaultPerPage = 20;

  int _requestEpoch = 0;

  @override
  StockProductsState build() {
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
    return const StockProductsState();
  }

  Future<void> loadInitial() async {
    if (state.isLoading || state.hasLoaded) return;
    await _fetchPage(page: 1, search: state.searchQuery, append: false);
  }

  Future<void> refresh() async {
    await _fetchPage(page: 1, search: state.searchQuery, append: false);
  }

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed == state.searchQuery && state.hasLoaded && state.error == null) {
      return;
    }
    await _fetchPage(page: 1, search: trimmed, append: false);
  }

  Future<void> loadNextPage() async {
    if (!state.canLoadMore) return;
    final nextPage = (state.pagination?.page ?? 1) + 1;
    await _fetchPage(
      page: nextPage,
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
    final authState = ref.read(authControllerProvider);
    if (!authState.isAuthenticated) {
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        error: const UnauthorizedException(
          message: 'Authentication is required to view stock products.',
          code: 'session_not_ready',
        ),
        isForbidden: false,
      );
      return;
    }

    final epoch = ++_requestEpoch;
    final isCashier = authState.role == FoundationUserRole.cashier;
    final storeId = authState.context?.activeStoreId;

    state = state.copyWith(
      searchQuery: search,
      isLoading: !append,
      isLoadingMore: append,
      clearError: true,
      isForbidden: false,
    );

    try {
      final repository = ref.read(inventoryRepositoryProvider);
      final result = await repository.listProducts(
        page: page,
        perPage: defaultPerPage,
        search: search,
        storeId: storeId,
        cursor: cursor,
      );
      if (_requestEpoch != epoch) return;

      final sanitizedItems = isCashier
          ? result.items
              .map((item) => item.redactedForCashier())
              .toList(growable: false)
          : result.items;

      final combined = append
          ? <StockProductSummary>[...state.items, ...sanitizedItems]
          : sanitizedItems;

      state = state.copyWith(
        items: combined,
        pagination: result.pagination,
        nextCursor: result.nextCursor,
        clearNextCursor: result.nextCursor == null,
        isLoading: false,
        isLoadingMore: false,
        hasLoaded: true,
        clearError: true,
        isForbidden: false,
      );
    } on ForbiddenException catch (error) {
      if (_requestEpoch != epoch) return;
      state = state.copyWith(
        items: append ? state.items : const <StockProductSummary>[],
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
        isForbidden: false,
      );
    } catch (_) {
      if (_requestEpoch != epoch) return;
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        hasLoaded: true,
        error: const ServerException(
          message: 'Unable to load stock products right now. Please try again.',
          code: 'stock_load_failed',
        ),
        isForbidden: false,
      );
    }
  }
}

final stockProductsProvider =
    NotifierProvider<StockProductsController, StockProductsState>(
  StockProductsController.new,
);
