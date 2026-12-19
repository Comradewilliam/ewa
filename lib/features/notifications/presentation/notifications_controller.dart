import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/models/api_envelopes.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../data/notification_repository.dart';
import '../domain/notification_models.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return ApiNotificationRepository(
    apiClient: ref.watch(apiClientProvider),
  );
});

final pushTokenProvider = Provider<PushTokenProvider>((ref) {
  return const UnprovisionedPushTokenProvider();
});

class NotificationsInboxState {
  const NotificationsInboxState({
    this.items = const <AppNotificationSummary>[],
    this.pagination,
    this.nextCursor,
    this.searchQuery = '',
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasLoaded = false,
    this.error,
    this.isForbidden = false,
  });

  final List<AppNotificationSummary> items;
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

  NotificationsInboxState copyWith({
    List<AppNotificationSummary>? items,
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
    return NotificationsInboxState(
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

class NotificationsInboxController extends Notifier<NotificationsInboxState> {
  static const int defaultPerPage = 20;

  int _requestEpoch = 0;

  @override
  NotificationsInboxState build() {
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
    return const NotificationsInboxState();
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
          message: 'Authentication is required to view notifications.',
          code: 'session_not_ready',
        ),
        isForbidden: false,
      );
      return;
    }

    final epoch = ++_requestEpoch;
    state = state.copyWith(
      searchQuery: search,
      isLoading: !append,
      isLoadingMore: append,
      clearError: true,
      isForbidden: false,
    );

    try {
      final result = await ref
          .read(notificationRepositoryProvider)
          .listNotifications(
            page: page,
            perPage: defaultPerPage,
            search: search,
            cursor: cursor,
          );
      if (_requestEpoch != epoch) return;

      final combined = append
          ? <AppNotificationSummary>[...state.items, ...result.items]
          : result.items;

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
        items: append ? state.items : const <AppNotificationSummary>[],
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
          message: 'Unable to load notifications right now. Please try again.',
          code: 'notifications_load_failed',
        ),
        isForbidden: false,
      );
    }
  }
}

final notificationsInboxProvider =
    NotifierProvider<NotificationsInboxController, NotificationsInboxState>(
  NotificationsInboxController.new,
);
