import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/auth_models.dart';
import '../domain/auth_state.dart';

/// Controls authentication state, stored-session restoration, and logout
/// synchronization while keeping production live login disabled in foundation.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState.initial();

  /// Restores a stored session on bootstrap if credentials exist in secure storage.
  ///
  /// - Missing credentials -> [AuthStatus.unauthenticated].
  /// - Valid access token -> fetches `/context` and restores session.
  /// - Expired access token -> refreshes atomically via `AuthTokenRefresher`
  ///   then fetches `/context`.
  /// - Rejected refresh / 401 -> clears invalid credentials and requires login.
  /// - Network timeout / unreachable -> preserves stored credentials and
  ///   exposes a recoverable error state (`canRetryRestore: true`).
  /// - Secure-storage failure -> surfaces a [AuthFailureKind.storage] error.
  Future<void> initializeSession() async {
    if (state.status != AuthStatus.initial) return;
    await _restoreSession();
  }

  /// Retries stored-session restoration after a recoverable offline/network error.
  Future<void> retrySessionRestore() async {
    if (!state.canRetryRestore && state.status != AuthStatus.initial) return;
    state = const AuthState.loading();
    await _restoreSession();
  }

  Future<void> _restoreSession() async {
    final storage = ref.read(secureStorageProvider);
    final refresher = ref.read(authTokenRefresherProvider);
    final fetchContext = ref.read(authContextFetcherProvider);
    final now = ref.read(clockProvider)();
    final startGeneration = refresher.sessionGeneration;

    final TokenData? storedTokens;
    try {
      storedTokens = await storage.readTokens();
    } on StorageException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.storage,
      );
      return;
    } catch (_) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = const AuthState.error(
        'Failed to access secure local credential storage.',
        failureKind: AuthFailureKind.storage,
      );
      return;
    }

    if (refresher.sessionGeneration != startGeneration) return;

    if (storedTokens == null) {
      refresher.markNoStoredSession(expectedGeneration: startGeneration);
      state = const AuthState.unauthenticated();
      return;
    }

    try {
      if (storedTokens.isExpiredAt(now)) {
        await refresher.refreshSerialized();
        if (refresher.sessionGeneration != startGeneration) return;
      } else {
        // S-06: Explicitly establish active in-memory session state before
        // sending protected GET /context during bootstrap/restoration.
        refresher.activateRestoredSession(
          storedTokens,
          expectedGeneration: startGeneration,
        );
      }

      final userContext = await fetchContext();
      if (refresher.sessionGeneration != startGeneration) return;

      final resolvedRole = _resolveRole(userContext);
      if (resolvedRole == null) {
        // Keep unknown Context.user schemas safe instead of guessing Owner privileges.
        state = const AuthState.error(
          'Session context did not contain a recognized user role mapping.',
          failureKind: AuthFailureKind.configuration,
        );
        return;
      }

      state = AuthState.authenticated(
        role: resolvedRole,
        context: userContext,
        isMockSession: false,
      );
    } on UnauthorizedException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return;
      refresher.invalidateSession();
      try {
        await storage.clearTokens();
      } on StorageException catch (cleanupError) {
        if (refresher.hasActiveSession) return;
        state = AuthState.error(
          cleanupError.message,
          failureKind: AuthFailureKind.storage,
        );
        return;
      } catch (_) {
        if (refresher.hasActiveSession) return;
        state = const AuthState.error(
          'Session was rejected (401), and clearing stored credentials failed.',
          failureKind: AuthFailureKind.storage,
        );
        return;
      }
      if (refresher.hasActiveSession) return;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.unauthorized,
      );
    } on ForbiddenException catch (error) {
      // 403 does not prove invalid credentials and must not suggest network retry.
      if (refresher.sessionGeneration != startGeneration) return;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.forbidden,
      );
    } on StorageException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.storage,
      );
    } on ConfigurationException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.configuration,
      );
    } on FormatException catch (_) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = const AuthState.error(
        'Received a malformed session context payload from the server.',
        failureKind: AuthFailureKind.configuration,
      );
    } on TypeError catch (_) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = const AuthState.error(
        'Received an incompatible session context schema from the server.',
        failureKind: AuthFailureKind.configuration,
      );
    } on NetworkTimeoutException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.networkRecoverable,
        canRetryRestore: true,
      );
    } on BackendUnreachableException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.networkRecoverable,
        canRetryRestore: true,
      );
    } on ServerException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return;
      if (error.code == 'invalid_response') {
        state = AuthState.error(
          error.message,
          failureKind: AuthFailureKind.configuration,
        );
        return;
      }
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.networkRecoverable,
        canRetryRestore: true,
      );
    } on RateLimitedException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.networkRecoverable,
        canRetryRestore: true,
      );
    } catch (_) {
      // Do not misclassify unexpected application errors as network retry failures.
      if (refresher.sessionGeneration != startGeneration) return;
      state = const AuthState.error(
        'An unexpected application error occurred while restoring the session.',
        failureKind: AuthFailureKind.unexpected,
      );
    }
  }

  /// Conservative role resolver pending client sample `Context.user` payloads.
  ///
  /// Returns `null` when unknown rather than inventing undocumented fields or
  /// assuming Business Owner privileges.
  static FoundationUserRole? _resolveRole(UserContext context) {
    final rawRole = context.user['role'];
    if (rawRole is! String) return null;
    return switch (rawRole.trim().toLowerCase()) {
      'business_owner' || 'owner' => FoundationUserRole.businessOwner,
      'cashier' => FoundationUserRole.cashier,
      _ => null,
    };
  }

  /// Validates login input locally and reports that live `/api/v1/auth/login`
  /// execution is gated until staging & schema completion.
  Future<void> submitLoginAttempt({
    required String phone,
    required String password,
  }) async {
    state = const AuthState.loading();
    await Future<void>.delayed(const Duration(milliseconds: 250));

    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty || password.length < 6) {
      state = const AuthState.error(
        'Enter a valid phone number and a password of at least 6 characters.',
      );
      return;
    }

    // Strict Task 005/005B constraint: do NOT perform production authentication requests.
    state = const AuthState.error(
      'Live authentication is disabled in Task 005 Flutter Foundation. '
      'Use the Foundation Preview actions below to inspect Owner or Cashier shells.',
    );
  }

  /// Opens a clearly labelled mock dashboard shell for UI/navigation verification.
  void enterMockShell(FoundationUserRole role) {
    final mockContext = switch (role) {
      FoundationUserRole.businessOwner => const UserContext(
          user: <String, dynamic>{
            'name': 'Demo Owner (Mock)',
            'role_preview': 'business_owner',
          },
          business: <String, dynamic>{
            'name': 'Demo Electronics Ltd (Mock)',
          },
          stores: <StoreSummary>[
            StoreSummary(id: 1, name: 'Main Branch (Mock)'),
            StoreSummary(id: 2, name: 'City Center Branch (Mock)'),
          ],
          activeStoreId: null,
        ),
      FoundationUserRole.cashier => const UserContext(
          user: <String, dynamic>{
            'name': 'Demo Cashier (Mock)',
            'role_preview': 'cashier',
          },
          business: <String, dynamic>{
            'name': 'Demo Electronics Ltd (Mock)',
          },
          stores: <StoreSummary>[
            StoreSummary(id: 1, name: 'Main Branch (Mock)'),
          ],
          activeStoreId: 1,
        ),
    };

    state = AuthState.authenticated(
      role: role,
      context: mockContext,
      isMockSession: true,
    );
  }

  void triggerErrorPreview(String message) {
    state = AuthState.error(message);
  }

  void clearError() {
    if (state.status == AuthStatus.error) {
      state = const AuthState.unauthenticated();
    }
  }

  /// Invalidates the current session generation in memory before clearing
  /// stored tokens, ensuring the UI immediately leaves `authenticated` state
  /// and surfacing any storage deletion failure distinctly.
  Future<void> logout() async {
    final refresher = ref.read(authTokenRefresherProvider);
    final logoutGeneration = refresher.invalidateSession();
    state = const AuthState.loading();

    try {
      await ref.read(secureStorageProvider).clearTokens();
    } on StorageException catch (error) {
      if (refresher.sessionGeneration != logoutGeneration) {
        await refresher.reconcileActiveSessionStorage();
        if (refresher.hasActiveSession) {
          return;
        }
      }
      state = AuthState.error(
        'Signed out locally, but failed to remove stored credentials: ${error.message}',
        failureKind: AuthFailureKind.storage,
      );
      return;
    } catch (_) {
      if (refresher.sessionGeneration != logoutGeneration &&
          refresher.hasActiveSession) {
        await refresher.reconcileActiveSessionStorage();
        return;
      }
      state = const AuthState.error(
        'Signed out locally, but failed to remove stored credentials from secure storage.',
        failureKind: AuthFailureKind.storage,
      );
      return;
    }

    if (refresher.sessionGeneration != logoutGeneration) {
      await refresher.reconcileActiveSessionStorage();
      if (refresher.hasActiveSession) {
        return;
      }
    }
    state = const AuthState.unauthenticated();
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
