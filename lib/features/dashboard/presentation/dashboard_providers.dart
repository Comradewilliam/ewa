import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../authentication/presentation/auth_controller.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_models.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return ApiDashboardRepository(
    apiClient: ref.watch(apiClientProvider),
  );
});

/// Store-scoped read-only Dashboard provider (`GET /api/v1/dashboard`).
///
/// Automatically refreshes when the authenticated session or `activeStoreId`
/// changes in [authControllerProvider].
final dashboardDataProvider =
    FutureProvider.autoDispose<DashboardData>((ref) async {
  final scope = ref.watch(
    authControllerProvider.select(
      (state) => (
        isAuthenticated: state.isAuthenticated,
        activeStoreId: state.context?.activeStoreId,
        userId: state.context?.user['id'],
        businessId: state.context?.business['id'],
      ),
    ),
  );

  if (!scope.isAuthenticated) {
    throw const UnauthorizedException(
      message: 'Authentication is required to load dashboard metrics.',
      code: 'session_not_ready',
    );
  }

  final repository = ref.watch(dashboardRepositoryProvider);
  return repository.fetchDashboard(storeId: scope.activeStoreId);
});

/// Tracks whether the non-blocking Out-of-Document-Credits popup has already
/// been shown for the active authenticated session/store scope, resetting
/// automatically on session/store change or manual dashboard refresh.
class OutOfCreditsNoticeNotifier extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(
      authControllerProvider.select(
        (state) => (
          isAuthenticated: state.isAuthenticated,
          activeStoreId: state.context?.activeStoreId,
          userId: state.context?.user['id'],
          businessId: state.context?.business['id'],
        ),
      ),
    );
    return false;
  }

  void markShown() => state = true;

  void resetForRefresh() => state = false;
}

final outOfCreditsNoticeShownProvider =
    NotifierProvider<OutOfCreditsNoticeNotifier, bool>(
  OutOfCreditsNoticeNotifier.new,
);
