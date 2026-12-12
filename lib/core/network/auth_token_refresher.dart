import 'dart:async';

import '../../features/authentication/domain/auth_models.dart';
import '../errors/app_exception.dart';
import '../security/secure_storage_service.dart';

typedef TokenRefreshExecutor = Future<TokenData> Function(String refreshToken);

/// Serializes refresh-token rotation across concurrent requests.
///
/// Because `POST /api/v1/auth/refresh` rotates the refresh token on every
/// successful refresh, concurrent `401` responses must await one in-flight
/// refresh and atomically persist the new token pair.
class AuthTokenRefresher {
  AuthTokenRefresher({
    required this.storage,
    required this.executor,
  });

  final SecureStorageService storage;
  final TokenRefreshExecutor executor;

  Completer<TokenData>? _inFlightRefresh;

  /// Ensures at most one refresh operation runs at any time.
  Future<TokenData> refreshSerialized() async {
    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing.future;
    }

    final completer = Completer<TokenData>();
    _inFlightRefresh = completer;

    try {
      final stored = await storage.readTokens();
      if (stored == null || stored.refreshToken.isEmpty) {
        throw const UnauthorizedException(
          message: 'No refresh token available.',
          code: 'missing_refresh_token',
        );
      }

      final nextTokens = await executor(stored.refreshToken);
      await storage.replaceTokensAtomically(nextTokens);
      completer.complete(nextTokens);
      return nextTokens;
    } catch (error, stackTrace) {
      if (error is UnauthorizedException) {
        await storage.clearTokens();
      }
      completer.completeError(error, stackTrace);
      rethrow;
    } finally {
      _inFlightRefresh = null;
    }
  }
}
