import 'dart:async';

import 'package:dio/dio.dart';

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

/// Serializes refresh-token rotation across concurrent requests and synchronizes
/// refresh and login token persistence across monotonic session generations.
class AuthTokenRefresher {
  AuthTokenRefresher({
    required this.storage,
    required this.executor,
  });

  final SecureStorageService storage;
  final TokenRefreshExecutor executor;

  Completer<TokenData>? _inFlightRefresh;
  int _sessionGeneration = 0;
  TokenData? _currentSessionTokens;

  /// Monotonically incremented whenever a session is established or invalidated.
  int get sessionGeneration => _sessionGeneration;

  /// Whether the latest session generation currently holds an active session.
  bool get hasActiveSession => _currentSessionTokens != null;

  /// Establishes a newly authenticated session with its own monotonic generation
  /// and persists its tokens, reconciling deterministically if superseded.
  Future<void> establishSessionTokens(TokenData tokens) async {
    final generation = ++_sessionGeneration;
    _inFlightRefresh = null;
    _currentSessionTokens = tokens;

    try {
      await storage.replaceTokensAtomically(tokens);
    } catch (_) {
      if (_sessionGeneration == generation) {
        _currentSessionTokens = null;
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
  }

  /// Reconciles storage so it converges to the newest generation's desired state
  /// (either the active session's tokens or cleared storage if logged out).
  Future<void> reconcileActiveSessionStorage() async {
    while (true) {
      final targetGeneration = _sessionGeneration;
      final targetTokens = _currentSessionTokens;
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

  /// Invalidates the current session generation (detaching any in-flight refresh)
  /// and returns the new generation number.
  int invalidateSession() {
    _sessionGeneration++;
    _inFlightRefresh = null;
    _currentSessionTokens = null;
    return _sessionGeneration;
  }

  /// Ensures at most one refresh operation runs for the active generation.
  Future<TokenData> refreshSerialized() {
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

  Future<void> _executeRefresh({
    required int generation,
    required Completer<TokenData> completer,
  }) async {
    try {
      final stored = await storage.readTokens();
      if (_sessionGeneration != generation) {
        throw const UnauthorizedException(
          message: 'Session was invalidated during token refresh.',
          code: 'session_invalidated',
        );
      }

      if (stored == null || stored.refreshToken.isEmpty) {
        throw const UnauthorizedException(
          message: 'No refresh token available.',
          code: 'missing_refresh_token',
        );
      }

      final nextTokens = await executor(stored.refreshToken);
      if (_sessionGeneration != generation) {
        throw const UnauthorizedException(
          message:
              'Session was invalidated before rotated tokens could be saved.',
          code: 'session_invalidated',
        );
      }

      await storage.replaceTokensAtomically(nextTokens);

      // Guard against logout or a newer session establishing while write ran.
      if (_sessionGeneration != generation) {
        await reconcileActiveSessionStorage();
        throw const UnauthorizedException(
          message: 'Session was invalidated while saving rotated tokens.',
          code: 'session_invalidated',
        );
      }

      _currentSessionTokens = nextTokens;
      if (!completer.isCompleted) {
        completer.complete(nextTokens);
      }
    } catch (error, stackTrace) {
      var reportedError = _normalizeError(error);
      var reportedStack = stackTrace;

      if (_sessionGeneration == generation &&
          reportedError is UnauthorizedException &&
          reportedError.code != 'session_invalidated') {
        try {
          await storage.clearTokens();
          if (_sessionGeneration == generation) {
            _currentSessionTokens = null;
          } else {
            await reconcileActiveSessionStorage();
          }
        } catch (cleanupError, cleanupStack) {
          // S-02: Preserve distinction between invalid refresh credentials and
          // storage cleanup failures without leaving callers hung.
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
/// Kept isolated from `ApiClient` to eliminate circular Riverpod dependencies
/// and prevent recursive 401 refresh interceptor loops.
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
          headers: <String, Object?>{
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'X-Request-Id': idGenerator.generateRequestId(),
          },
        ),
      );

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
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        connectivityMonitor?.reportBackendReachability(
          BackendReachabilityStatus.unreachable,
        );
      } else if (error.response != null) {
        connectivityMonitor?.reportBackendReachability(
          BackendReachabilityStatus.reachable,
        );
      }

      logger.warning(
        'AUTH_REFRESH',
        'Token refresh failed',
        <String, Object?>{
          'status': error.response?.statusCode,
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
