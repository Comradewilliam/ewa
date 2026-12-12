import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/authentication/domain/auth_state.dart';
import '../../features/authentication/presentation/auth_controller.dart';
import '../../features/authentication/presentation/login_screen.dart';
import '../../features/authentication/presentation/splash_screen.dart';
import '../../features/dashboard/presentation/cashier_dashboard_shell.dart';
import '../../features/dashboard/presentation/owner_dashboard_shell.dart';
import 'app_routes.dart';

/// Listenable bridge notifying GoRouter whenever [AuthState] changes.
class RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = RouterRefreshNotifier();
  ref.onDispose(refreshListenable.dispose);

  ref.listen<AuthState>(
    authControllerProvider,
    (_, _) => refreshListenable.notify(),
  );

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.status == AuthStatus.initial) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (!authState.isAuthenticated) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      final targetDashboard = authState.role == FoundationUserRole.cashier
          ? AppRoutes.cashierDashboard
          : AppRoutes.ownerDashboard;

      if (location == AppRoutes.splash || location == AppRoutes.login) {
        return targetDashboard;
      }

      if (authState.role == FoundationUserRole.cashier &&
          location == AppRoutes.ownerDashboard) {
        return AppRoutes.cashierDashboard;
      }

      if (authState.role == FoundationUserRole.businessOwner &&
          location == AppRoutes.cashierDashboard) {
        return AppRoutes.ownerDashboard;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.ownerDashboard,
        builder: (context, state) => const OwnerDashboardShell(),
      ),
      GoRoute(
        path: AppRoutes.cashierDashboard,
        builder: (context, state) => const CashierDashboardShell(),
      ),
    ],
  );
});
