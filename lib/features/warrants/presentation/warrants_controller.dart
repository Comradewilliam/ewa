import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/models/api_envelopes.dart';
import '../../authentication/domain/auth_state.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../data/warrant_repository.dart';
import '../domain/warrant_models.dart';

final warrantRepositoryProvider = Provider<WarrantRepository>((ref) {
  return ApiWarrantRepository(
    apiClient: ref.watch(apiClientProvider),
  );
});

/// Immutable UI state for the read-only Warrants directory.
class WarrantsDirectoryState {
  const WarrantsDirectoryState({
    this.items = const <WarrantSummary>[],
    this.pagination,
    this.nextCursor,
    this.searchQuery = '',
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.error,
    this.isForbidden = false,
  });

  final List<WarrantSummary> items;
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

  WarrantsDirectoryState copyWith({
    List<WarrantSummary>? items,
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
    return WarrantsDirectoryState(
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

/// Manages searchable, paginated read-only `GET /warrants` state scoped to
/// [authControllerProvider].
///
/// Crucially, `403 Forbidden` responses are captured in [WarrantsDirectoryState]
/// (`isForbidden = true`) without invalidating or logging out the session.
class WarrantsDirectoryController extends Notifier<WarrantsDirectoryState> {
  static const int defaultPerPage = 20;

  int _requestEpoch = 0;

  @override
  WarrantsDirectoryState build() {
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
    return const WarrantsDirectoryState();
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
          message: 'Authentication is required to view warrants.',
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
      final repository = ref.read(warrantRepositoryProvider);
      final result = await repository.listWarrants(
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
          ? <WarrantSummary>[...state.items, ...sanitizedItems]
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
      // Preserve session: 403 Forbidden on Cashier/Owner module must NEVER log out.
      state = state.copyWith(
        items: append ? state.items : const <WarrantSummary>[],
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
          message: 'Unable to load warrants right now. Please try again.',
          code: 'warrants_load_failed',
        ),
        isForbidden: false,
      );
    }
  }
}

final warrantsDirectoryProvider =
    NotifierProvider<WarrantsDirectoryController, WarrantsDirectoryState>(
  WarrantsDirectoryController.new,
);
