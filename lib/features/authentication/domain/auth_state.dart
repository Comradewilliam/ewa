import 'auth_models.dart';

/// Supported dashboard shell previews during the foundation phase.
///
/// Exact backend `role` string values inside `Context.user` are pending schema
/// confirmation from the client.
enum FoundationUserRole {
  businessOwner,
  cashier;

  String get displayLabel => switch (this) {
        FoundationUserRole.businessOwner => 'Business Owner (Mock)',
        FoundationUserRole.cashier => 'Cashier (Mock)',
      };
}

enum AuthStatus {
  initial,
  unauthenticated,
  loading,
  authenticated,
  error,
}

/// Immutable authentication state for the foundation router and screens.
class AuthState {
  const AuthState({
    required this.status,
    this.role,
    this.context,
    this.errorMessage,
    this.isMockSession = false,
  });

  const AuthState.initial() : this(status: AuthStatus.initial);

  const AuthState.unauthenticated() : this(status: AuthStatus.unauthenticated);

  const AuthState.loading() : this(status: AuthStatus.loading);

  const AuthState.authenticated({
    required FoundationUserRole role,
    UserContext? context,
    bool isMockSession = true,
  }) : this(
          status: AuthStatus.authenticated,
          role: role,
          context: context,
          isMockSession: isMockSession,
        );

  const AuthState.error(String message)
      : this(
          status: AuthStatus.error,
          errorMessage: message,
        );

  final AuthStatus status;
  final FoundationUserRole? role;
  final UserContext? context;
  final String? errorMessage;
  final bool isMockSession;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading => status == AuthStatus.loading;
}
