import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/security/secure_storage_service.dart';
import '../domain/auth_models.dart';
import '../domain/auth_state.dart';

/// Controls production authentication, stored-session restoration, role-aware
/// context updates, and synchronized local + remote logout.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState.initial();

  static String? _boundedDeviceString(String value, int maxLength) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length <= maxLength
        ? trimmed
        : trimmed.substring(0, maxLength);
  }

  static String _currentPlatform() {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => 'unknown',
    };
  }

  /// Restores a stored session on bootstrap if credentials exist in secure storage.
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
        // Explicitly establish active in-memory session state before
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
        refresher.invalidateSession();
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
      if (refresher.sessionGeneration != startGeneration) return;
      state = const AuthState.error(
        'An unexpected application error occurred while restoring the session.',
        failureKind: AuthFailureKind.unexpected,
      );
    }
  }

  /// Signs in via documented `POST /api/v1/auth/login`, validates backend
  /// `Context` role authority, persists tokens atomically, and routes cleanly.
  Future<void> submitLoginAttempt({
    required String phone,
    required String password,
  }) async {
    if (state.isLoading) return;

    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty || password.length < 6) {
      state = const AuthState.error(
        'Enter a valid phone number and a password of at least 6 characters.',
        failureKind: AuthFailureKind.validation,
      );
      return;
    }

    state = const AuthState.loading();

    final storage = ref.read(secureStorageProvider);
    final refresher = ref.read(authTokenRefresherProvider);
    final repository = ref.read(authRepositoryProvider);

    String? deviceId;
    if (storage is DeviceIdentityStorage) {
      try {
        deviceId = await (storage as DeviceIdentityStorage).getOrCreateDeviceId();
      } catch (_) {
        deviceId = null;
      }
    }

    String? osVersion;
    if (!kIsWeb) {
      try {
        osVersion = _boundedDeviceString(Platform.operatingSystemVersion, 64);
      } catch (_) {
        osVersion = null;
      }
    }

    final request = LoginRequest(
      phone: cleanPhone,
      password: password,
      deviceId: deviceId,
      platform: _currentPlatform(),
      appVersion: '1.0.0',
      osVersion: osVersion,
    );

    try {
      final authData = await repository.login(request);
      final role = _resolveRole(authData.context);
      if (role == null) {
        refresher.invalidateSession();
        state = const AuthState.error(
          'Authentication succeeded, but backend context did not contain a recognized Business Owner or Cashier role.',
          failureKind: AuthFailureKind.configuration,
        );
        return;
      }

      await refresher.establishSessionTokens(authData.tokens);
      if (!refresher.hasActiveSession) {
        return;
      }

      state = AuthState.authenticated(
        role: role,
        context: authData.context,
        isMockSession: false,
      );
    } on ValidationException catch (error) {
      state = AuthState.error(
        _formatValidationMessage(error),
        failureKind: AuthFailureKind.validation,
      );
    } on UnauthorizedException catch (error) {
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.unauthorized,
      );
    } on ForbiddenException catch (error) {
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.forbidden,
      );
    } on RateLimitedException catch (error) {
      final waitNote = error.retryAfterSeconds != null
          ? ' Please wait ${error.retryAfterSeconds} seconds before retrying.'
          : '';
      state = AuthState.error(
        '${error.message}$waitNote',
        failureKind: AuthFailureKind.networkRecoverable,
      );
    } on StorageException catch (error) {
      refresher.invalidateSession();
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.storage,
      );
    } on ConfigurationException catch (error) {
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.configuration,
      );
    } on FormatException catch (_) {
      state = const AuthState.error(
        'Received a malformed authentication response from the server.',
        failureKind: AuthFailureKind.configuration,
      );
    } on TypeError catch (_) {
      state = const AuthState.error(
        'Received an incompatible authentication schema from the server.',
        failureKind: AuthFailureKind.configuration,
      );
    } on NetworkTimeoutException catch (error) {
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.networkRecoverable,
      );
    } on BackendUnreachableException catch (error) {
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.networkRecoverable,
      );
    } on ServerException catch (error) {
      state = AuthState.error(
        error.message,
        failureKind: error.code == 'invalid_response'
            ? AuthFailureKind.configuration
            : AuthFailureKind.networkRecoverable,
      );
    } catch (_) {
      state = const AuthState.error(
        'An unexpected application error occurred while signing in.',
        failureKind: AuthFailureKind.unexpected,
      );
    }
  }

  /// Performs a read-only refresh of the authenticated `/context` or `/me` payload.
  Future<UserContext?> refreshSessionContext({bool useMeEndpoint = false}) async {
    if (!state.isAuthenticated || state.isMockSession) {
      return state.context;
    }

    final refresher = ref.read(authTokenRefresherProvider);
    final repository = ref.read(authRepositoryProvider);
    final startGeneration = refresher.sessionGeneration;

    try {
      final updated = useMeEndpoint
          ? await repository.fetchMe()
          : await repository.fetchContext();
      if (refresher.sessionGeneration != startGeneration ||
          !refresher.hasActiveSession) {
        return null;
      }

      final role = _resolveRole(updated);
      if (role == null) {
        refresher.invalidateSession();
        state = const AuthState.error(
          'Updated context is missing a recognized user role mapping.',
          failureKind: AuthFailureKind.configuration,
        );
        return null;
      }

      state = AuthState.authenticated(
        role: role,
        context: updated,
        isMockSession: false,
      );
      return updated;
    } on UnauthorizedException catch (error) {
      if (refresher.sessionGeneration != startGeneration) return null;
      refresher.invalidateSession();
      try {
        await ref.read(secureStorageProvider).clearTokens();
      } on StorageException catch (cleanupError) {
        if (refresher.hasActiveSession) return null;
        state = AuthState.error(
          cleanupError.message,
          failureKind: AuthFailureKind.storage,
        );
        return null;
      }
      if (refresher.hasActiveSession) return null;
      state = AuthState.error(
        error.message,
        failureKind: AuthFailureKind.unauthorized,
      );
      return null;
    }
  }

  static String _formatValidationMessage(ValidationException error) {
    if (error.fields.isEmpty) return error.message;
    final details = error.fields.entries
        .expand((entry) => entry.value)
        .map((m) => m.trim())
        .where((m) => m.isNotEmpty)
        .take(3)
        .toList(growable: false);
    if (details.isEmpty) return error.message;
    return details.join(' ');
  }

  /// Conservative backend role resolver from documented `Context` payloads.
  ///
  /// Returns `null` when missing or unrecognized so restricted callers cannot
  /// obtain Owner/Cashier permissions by assumption.
  static FoundationUserRole? _resolveRole(UserContext context) {
    final rawRole = context.user['role'] ?? context.extra['role'];
    if (rawRole is! String) return null;
    return switch (rawRole.trim().toLowerCase()) {
      'business_owner' || 'owner' => FoundationUserRole.businessOwner,
      'cashier' || 'employee' => FoundationUserRole.cashier,
      _ => null,
    };
  }

  /// Test helper seeding an in-memory authenticated shell without network IO.
  @visibleForTesting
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

  /// Immediately invalidates the local session and leaves `authenticated` state,
  /// deletes stored credentials, and revokes the session remotely via
  /// `POST /auth/logout` using the captured session credential.
  ///
  /// Remote revocation failures and storage cleanup failures never leave the
  /// local user authenticated or permit stale stored tokens to be reused.
  Future<void> logout() async {
    final wasMockSession = state.isMockSession;
    final refresher = ref.read(authTokenRefresherProvider);
    final storage = ref.read(secureStorageProvider);
    final repository = ref.read(authRepositoryProvider);

    var capturedAccessToken = refresher.currentAccessToken;
    final logoutGeneration = refresher.invalidateSession();
    state = const AuthState.loading();

    if (!wasMockSession &&
        (capturedAccessToken == null || capturedAccessToken.isEmpty)) {
      try {
        capturedAccessToken = (await storage.readTokens())?.accessToken;
      } catch (_) {
        capturedAccessToken = null;
      }
    }

    StorageException? cleanupError;
    try {
      await storage.clearTokens();
    } on StorageException catch (error) {
      cleanupError = error;
    } catch (_) {
      cleanupError = const StorageException(
        message: 'Failed to remove stored credentials from secure storage.',
      );
    }

    if (refresher.sessionGeneration != logoutGeneration) {
      await refresher.reconcileActiveSessionStorage();
      if (refresher.hasActiveSession) {
        return;
      }
    }

    // Exit loading immediately once local invalidation and cleanup settle so
    // the Login UI stays responsive and ready for a new sign-in even if remote
    // revocation is slow or offline.
    if (cleanupError != null) {
      state = AuthState.error(
        'Signed out locally, but failed to remove stored credentials: ${cleanupError.message}',
        failureKind: AuthFailureKind.storage,
      );
    } else {
      state = const AuthState.unauthenticated();
    }

    if (!wasMockSession &&
        capturedAccessToken != null &&
        capturedAccessToken.isNotEmpty) {
      try {
        await repository.logoutRemote(capturedAccessToken);
      } catch (_) {
        // Remote logout failure must never restore local session or keep user signed in.
      }

      if (refresher.sessionGeneration != logoutGeneration) {
        await refresher.reconcileActiveSessionStorage();
        if (refresher.hasActiveSession) {
          return;
        }
      }
    }
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
