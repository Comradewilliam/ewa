import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../features/authentication/domain/auth_models.dart';
import '../../shared/models/api_envelopes.dart';
import '../config/app_config.dart';
import '../errors/app_exception.dart';
import '../errors/error_mapper.dart';
import '../security/app_logger.dart';
import '../security/secure_storage_service.dart';
import 'connectivity_monitor.dart';
import 'endpoint_policy.dart';
import 'idempotency_key_generator.dart';

typedef TokenRefreshExecutor = Future<TokenData> Function(String refreshToken);

/// Explicit in-memory session readiness state shared between [AuthTokenRefresher],
/// `AuthController`, and `ApiClient`.
///
/// Enforces fail-closed access control:
/// - [uninitialized]: rejects all protected API requests.
/// - [restoring]: permits only the authorized bootstrap `GET /context` request.
/// - [active]: permits protected endpoints governed by [EndpointPolicy].
/// - [invalidated]: rejects all protected requests and never reuses stale tokens.
enum InMemorySessionState {
  uninitialized,
  restoring,
  active,
  invalidated,
}

/// Serializes refresh-token rotation across concurrent requests and enforces
/// monotonic session generations and fail-closed readiness states.
class AuthTokenRefresher {
  AuthTokenRefresher({
    required this.storage,
    required this.executor,
  });

  final SecureStorageService storage;
  final TokenRefreshExecutor executor;

  Completer<TokenData>? _inFlightRefresh;
  int _sessionGeneration = 0;
  InMemorySessionState _sessionState = InMemorySessionState.uninitialized;
  TokenData? _currentSessionTokens;

  /// Monotonically incremented whenever a session is established or invalidated.
  int get sessionGeneration => _sessionGeneration;

  /// Explicit in-memory session readiness state.
  InMemorySessionState get sessionState => _sessionState;

  /// Whether a session is fully validated and marked active in memory.
  bool get hasActiveSession =>
      _sessionState == InMemorySessionState.active &&
      _currentSessionTokens != null;

  /// Whether the current in-memory session has been invalidated (logout or
  /// definitive 401), even if local `clearTokens()` failed.
  bool get isSessionInvalidated =>
      _sessionState == InMemorySessionState.invalidated;

  /// Current active access token in memory, used to capture session credentials
  /// for remote logout revocation prior to local invalidation.
  String? get currentAccessToken =>
      _sessionState == InMemorySessionState.active
          ? _currentSessionTokens?.accessToken
          : null;

  /// Test-only helper for unit tests exercising active-session 401 refresh
  /// flows on pre-seeded storage without modifying storage counters.
  @visibleForTesting
  void markActiveSessionForTest(TokenData tokens) {
    _currentSessionTokens = tokens;
    _sessionState = InMemorySessionState.active;
  }

  bool get _isRefreshLifecyclePermitted =>
      _sessionState == InMemorySessionState.active ||
      _sessionState == InMemorySessionState.restoring;

  /// Transitions the session into [InMemorySessionState.restoring] so only the
  /// authorized bootstrap `GET /context` call may run while validating storage.
  void beginSessionRestoration(
    TokenData storedTokens, {
    required int expectedGeneration,
  }) {
    if (_sessionGeneration != expectedGeneration ||
        _sessionState != InMemorySessionState.uninitialized) {
      throw const UnauthorizedException(
        message: 'Session was invalidated before restoration could begin.',
        code: 'session_invalidated',
      );
    }
    _currentSessionTokens = storedTokens;
    _sessionState = InMemorySessionState.restoring;
  }

  /// Marks restoration complete and transitions to [InMemorySessionState.active]
  /// only after `GET /context` and role validation succeed.
  void completeSessionRestoration(
    TokenData? activeTokens, {
    required int expectedGeneration,
  }) {
    final resolvedTokens = activeTokens ?? _currentSessionTokens;
    if (_sessionGeneration != expectedGeneration ||
        _sessionState != InMemorySessionState.restoring ||
        resolvedTokens == null) {
      throw const UnauthorizedException(
        message: 'Session restoration state changed before activation.',
        code: 'session_invalidated',
      );
    }
    _currentSessionTokens = resolvedTokens;
    _sessionState = InMemorySessionState.active;
  }

  /// Steps back from [InMemorySessionState.restoring] to
  /// [InMemorySessionState.uninitialized] after a recoverable offline/server
  /// error so protected endpoints stay fail-closed while preserving credentials
  /// for retry.
  void failSessionRestorationRecoverably({required int expectedGeneration}) {
    if (_sessionGeneration != expectedGeneration ||
        _sessionState != InMemorySessionState.restoring) {
      return;
    }
    _inFlightRefresh = null;
    _currentSessionTokens = null;
    _sessionState = InMemorySessionState.uninitialized;
  }

  /// Marks bootstrap completion with no stored credentials.
  void markNoStoredSession({required int expectedGeneration}) {
    if (_sessionGeneration != expectedGeneration ||
        _sessionState != InMemorySessionState.uninitialized) {
      return;
    }
    _inFlightRefresh = null;
    _currentSessionTokens = null;
    _sessionState = InMemorySessionState.invalidated;
  }

  /// Establishes a newly authenticated session with its own monotonic generation.
  ///
  /// Keeps session readiness non-active (`uninitialized`) while storage
  /// persistence is pending, transitioning to [InMemorySessionState.active]
  /// only after `replaceTokensAtomically` succeeds without being superseded.
  Future<void> establishSessionTokens(TokenData tokens) async {
    final generation = ++_sessionGeneration;
    _inFlightRefresh = null;
    _currentSessionTokens = tokens;
    _sessionState = InMemorySessionState.uninitialized;

    try {
      await storage.replaceTokensAtomically(tokens);
    } catch (_) {
      if (_sessionGeneration == generation) {
        _currentSessionTokens = null;
        _sessionState = InMemorySessionState.invalidated;
      } else {
        await reconcileActiveSessionStorage();
      }
      rethrow;
    }

    if (_sessionGeneration != generation) {
      await reconcileActiveSessionStorage();
      throw const UnauthorizedException(
        message: 'Session establishment was superseded by a newer transition.',
        code: 'session_invalidated',
      );
    }

    _sessionState = InMemorySessionState.active;
  }

  /// Reconciles storage so it converges to the newest generation's desired state
  /// (either the newer login's tokens or cleared storage if logged out).
  Future<void> reconcileActiveSessionStorage() async {
    while (true) {
      final targetGeneration = _sessionGeneration;
      final targetTokens =
          _sessionState != InMemorySessionState.invalidated
              ? _currentSessionTokens
              : null;
      if (targetTokens != null) {
        await storage.replaceTokensAtomically(targetTokens);
      } else {
        await storage.clearTokens();
      }
      if (_sessionGeneration == targetGeneration) {
        return;
      }
    }
  }

  /// Synchronously invalidates the current session generation in memory
  /// (detaching any in-flight refresh) and returns the new generation number.
  int invalidateSession() {
    _sessionGeneration++;
    _inFlightRefresh = null;
    _currentSessionTokens = null;
    _sessionState = InMemorySessionState.invalidated;
    return _sessionGeneration;
  }

  /// Ensures at most one refresh operation runs for the active or restoring
  /// session generation and explicitly rejects uninitialized or invalidated states.
  Future<TokenData> refreshSerialized() {
    if (_sessionState == InMemorySessionState.invalidated) {
      return Future<TokenData>.error(
        const UnauthorizedException(
          message: 'Session has been invalidated; please sign in again.',
          code: 'session_invalidated',
        ),
      );
    }

    if (_sessionState == InMemorySessionState.uninitialized) {
      return Future<TokenData>.error(
        const UnauthorizedException(
          message:
              'Session is not initialized; login or authorized restoration is required before refreshing.',
          code: 'session_not_ready',
        ),
      );
    }

    if (_currentSessionTokens == null) {
      return Future<TokenData>.error(
        const UnauthorizedException(
          message:
              'In-memory session context is missing; cannot execute token refresh.',
          code: 'session_not_ready',
        ),
      );
    }

    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing.future;
    }

    final generation = _sessionGeneration;
    final completer = Completer<TokenData>();
    _inFlightRefresh = completer;

    unawaited(_executeRefresh(generation: generation, completer: completer));
    return completer.future;
  }

  void _ensureLifecyclePermittedForRefresh(int generation) {
    if (_sessionGeneration != generation ||
        _sessionState == InMemorySessionState.invalidated) {
      throw const UnauthorizedException(
        message: 'Session was invalidated during token refresh.',
        code: 'session_invalidated',
      );
    }
    if (!_isRefreshLifecyclePermitted || _currentSessionTokens == null) {
      throw const UnauthorizedException(
        message: 'Session is no longer in a valid lifecycle state for refresh.',
        code: 'session_not_ready',
      );
    }
  }

  Future<void> _executeRefresh({
    required int generation,
    required Completer<TokenData> completer,
  }) async {
    try {
      _ensureLifecyclePermittedForRefresh(generation);
      final stored = await storage.readTokens();
      _ensureLifecyclePermittedForRefresh(generation);

      if (stored == null || stored.refreshToken.isEmpty) {
        throw const UnauthorizedException(
          message: 'No refresh token available.',
          code: 'missing_refresh_token',
        );
      }

      final nextTokens = await executor(stored.refreshToken);
      _ensureLifecyclePermittedForRefresh(generation);

      await storage.replaceTokensAtomically(nextTokens);

      // Guard against logout, recoverable step-back, or a newer session establishing while write ran.
      if (_sessionGeneration != generation ||
          _sessionState == InMemorySessionState.invalidated ||
          !_isRefreshLifecyclePermitted ||
          _currentSessionTokens == null) {
        await reconcileActiveSessionStorage();
        if (_sessionGeneration != generation ||
            _sessionState == InMemorySessionState.invalidated) {
          throw const UnauthorizedException(
            message: 'Session was invalidated while saving rotated tokens.',
            code: 'session_invalidated',
          );
        }
        throw const UnauthorizedException(
          message: 'Session is no longer ready after saving rotated tokens.',
          code: 'session_not_ready',
        );
      }

      _currentSessionTokens = nextTokens;
      // S07 & S10: Never promote a non-active session to `active` here.
      // `active` stays `active`; cold-start `restoring` stays `restoring`
      // until GET /context and role validation succeed.
      if (!completer.isCompleted) {
        completer.complete(nextTokens);
      }
    } catch (error, stackTrace) {
      var reportedError = _normalizeError(error);
      var reportedStack = stackTrace;

      if (_sessionGeneration == generation &&
          reportedError is UnauthorizedException &&
          reportedError.code != 'session_invalidated' &&
          reportedError.code != 'session_not_ready') {
        // S-06: Mark the session invalidated in memory IMMEDIATELY before
        // attempting storage deletion, so even if clearTokens() throws, stale
        // stored tokens cannot be reused by ApiClient or refreshSerialized().
        _currentSessionTokens = null;
        _sessionState = InMemorySessionState.invalidated;

        try {
          await storage.clearTokens();
          if (_sessionGeneration != generation) {
            await reconcileActiveSessionStorage();
          }
        } catch (cleanupError, cleanupStack) {
          reportedError = cleanupError is StorageException
              ? StorageException(
                  message:
                      'Refresh credentials were rejected (401), and clearing stored credentials failed: ${cleanupError.message}',
                  code: 'session_cleanup_failed',
                )
              : const StorageException(
                  message:
                      'Refresh credentials were rejected (401), and clearing stored credentials failed.',
                  code: 'session_cleanup_failed',
                );
          reportedStack = cleanupStack;
        }
      }

      if (!completer.isCompleted) {
        completer.completeError(reportedError, reportedStack);
      }
    } finally {
      if (identical(_inFlightRefresh, completer)) {
        _inFlightRefresh = null;
      }
    }
  }

  static AppException _normalizeError(Object error) {
    if (error is AppException) return error;
    if (error is DioException) {
      if (error.error is AppException) {
        return error.error! as AppException;
      }
      return ErrorMapper.fromDioException(error);
    }
    return const ServerException(
      message: 'Unexpected error during token refresh.',
      code: 'refresh_failed',
    );
  }
}

/// Dedicated unauthenticated transport executor for `POST /auth/refresh`.
///
/// Explicitly disables HTTP redirects (`followRedirects: false`, `maxRedirects: 0`)
/// and rejects any 3xx response to eliminate redirect-based leakage or downgrade.
class DioAuthRefreshExecutor {
  DioAuthRefreshExecutor({
    required AppConfig config,
    required this.logger,
    required this.idGenerator,
    this.connectivityMonitor,
    Dio? dioOverride,
  })  : _config = config,
        _dio = dioOverride ??
            Dio(
              BaseOptions(
                baseUrl: config.apiBaseUrl,
                connectTimeout: config.connectTimeout,
                receiveTimeout: config.receiveTimeout,
                sendTimeout: config.sendTimeout,
                followRedirects: false,
                maxRedirects: 0,
                headers: const <String, Object?>{
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            );

  final AppConfig _config;
  final AppLogger logger;
  final IdempotencyKeyGenerator idGenerator;
  final ConnectivityMonitor? connectivityMonitor;
  final Dio _dio;

  static AppException _rejectRedirectResponse({
    required Uri baseUri,
    required Response<dynamic> response,
  }) {
    final location = response.headers.value('location');
    if (location != null && location.trim().isNotEmpty) {
      EndpointPolicy.validateRedirectLocation(
        baseUri: baseUri,
        requestUri: response.requestOptions.uri,
        location: location,
      );
    }
    return ValidationException(
      message:
          'Unexpected HTTP ${response.statusCode} redirect on POST /auth/refresh rejected.',
      code: 'unexpected_redirect_rejected',
      statusCode: response.statusCode ?? 302,
    );
  }

  Future<TokenData> call(String refreshToken) async {
    final baseUri = EndpointPolicy.validateBaseUrl(_config.apiBaseUrl);
    final policy = EndpointPolicy.resolve(
      method: 'POST',
      path: '/auth/refresh',
    );
    EndpointPolicy.validateRequestDestination(
      baseUri: baseUri,
      rawPath: policy.normalizedPath,
    );
    assert(!policy.requiresAuth);
    assert(!policy.includeAppVariant);
    assert(!policy.requiresIdempotencyKey);

    try {
      final response = await _dio.post<Object?>(
        policy.normalizedPath,
        data: RefreshRequest(refreshToken: refreshToken).toJson(),
        options: Options(
          followRedirects: false,
          maxRedirects: 0,
          headers: <String, Object?>{
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'X-Request-Id': idGenerator.generateRequestId(),
          },
        ),
      );

      final status = response.statusCode;
      if (status != null && status >= 300 && status < 400) {
        throw _rejectRedirectResponse(baseUri: baseUri, response: response);
      }

      connectivityMonitor?.reportBackendReachability(
        BackendReachabilityStatus.reachable,
      );

      final rawData = response.data;
      if (rawData is! Map) {
        throw const ServerException(
          message: 'Invalid token refresh response envelope.',
          code: 'invalid_response',
        );
      }

      final envelope = SuccessEnvelope.fromJson<TokenData>(
        Map<String, dynamic>.from(rawData),
        (raw) {
          if (raw is! Map) {
            throw const FormatException(
              'Missing TokenData object in refresh response.',
            );
          }
          return TokenData.fromJson(Map<String, dynamic>.from(raw));
        },
      );
      return envelope.data;
    } on DioException catch (error) {
      final response = error.response;
      final status = response?.statusCode;
      if (response != null && status != null && status >= 300 && status < 400) {
        throw _rejectRedirectResponse(baseUri: baseUri, response: response);
      }

      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        connectivityMonitor?.reportBackendReachability(
          BackendReachabilityStatus.unreachable,
        );
      } else if (response != null) {
        connectivityMonitor?.reportBackendReachability(
          BackendReachabilityStatus.reachable,
        );
      }

      logger.warning(
        'AUTH_REFRESH',
        'Token refresh failed',
        <String, Object?>{
          'status': status,
          'type': error.type.name,
        },
      );

      if (error.error is AppException) {
        throw error.error! as AppException;
      }
      throw ErrorMapper.fromDioException(error);
    } on FormatException catch (error) {
      logger.warning(
        'AUTH_REFRESH',
        'Malformed token refresh response payload',
        <String, Object?>{'detail': error.message},
      );
      throw const ServerException(
        message: 'Malformed token refresh response payload.',
        code: 'invalid_response',
      );
    } on TypeError catch (error) {
      logger.warning(
        'AUTH_REFRESH',
        'Incompatible token refresh response schema',
        <String, Object?>{'detail': error.toString()},
      );
      throw const ServerException(
        message: 'Incompatible token refresh response schema.',
        code: 'invalid_response',
      );
    }
  }
}
