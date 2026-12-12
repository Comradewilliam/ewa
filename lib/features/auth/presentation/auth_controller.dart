import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../domain/auth_models.dart';
import '../domain/auth_state.dart';

/// Controls foundation authentication UI states without executing live API calls.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState.initial();

  /// Completes initial splash bootstrap check (local only; no production API call).
  Future<void> initializeSession() async {
    if (state.status != AuthStatus.initial) return;
    final storage = ref.read(secureStorageProvider);
    try {
      await storage.readTokens();
    } catch (_) {
      // Ignore storage failure during foundation bootstrap and route to login.
    }
    state = const AuthState.unauthenticated();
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

    // Strict Task 005 constraint: do NOT perform production authentication requests.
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

  Future<void> logout() async {
    await ref.read(secureStorageProvider).clearTokens();
    state = const AuthState.unauthenticated();
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
