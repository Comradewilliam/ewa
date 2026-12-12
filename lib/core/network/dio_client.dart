import 'package:dio/dio.dart';

import '../../features/authentication/domain/auth_models.dart';
import '../config/app_config.dart';
import '../errors/app_exception.dart';
import '../errors/error_mapper.dart';
import '../security/app_logger.dart';
import '../security/secure_storage_service.dart';
import 'auth_token_refresher.dart';
import 'connectivity_monitor.dart';
import 'endpoint_policy.dart';
import 'idempotency_key_generator.dart';

/// Base HTTP client configured for the documented `/api/v1` contract.
///
/// Safeguards:
/// - Enforces centralized [EndpointPolicy] rules for `Authorization`,
///   `X-App-Variant`, `Idempotency-Key`, and refresh-retry eligibility.
/// - Rejects documented idempotent mutations when a valid UUID
///   `Idempotency-Key` is missing.
/// - Does NOT automatically replay arbitrary non-idempotent mutations after `401`
///   or any HTTP `5xx`/network failures.
/// - Propagates refresh transport/storage errors instead of masking them as `401`.
/// - Keeps the underlying [Dio] transport private to prevent policy bypasses.
class ApiClient {
  ApiClient({
    required AppConfig config,
    required this.storage,
    required this.logger,
    required this.idGenerator,
    this.connectivityMonitor,
    this.tokenRefresher,
    Dio? dioOverride,
  })  : _config = config,
        _dio = dioOverride ??
            Dio(
              BaseOptions(
                baseUrl: config.apiBaseUrl,
                connectTimeout: config.connectTimeout,
                receiveTimeout: config.receiveTimeout,
                sendTimeout: config.sendTimeout,
                headers: <String, Object?>{
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    _configureInterceptors();
  }

  final AppConfig _config;
  final SecureStorageService storage;
  final AppLogger logger;
  final IdempotencyKeyGenerator idGenerator;
  final ConnectivityMonitor? connectivityMonitor;
  final AuthTokenRefresher? tokenRefresher;
  final Dio _dio;

  static const Set<String> _idempotentMethods = <String>{'GET', 'HEAD', 'OPTIONS'};

  static bool isIdempotentMethod(String method) =>
      _idempotentMethods.contains(method.toUpperCase());

  static void _removeHeaderCaseInsensitive(
    Map<String, dynamic> headers,
    String targetName,
  ) {
    final lower = targetName.toLowerCase();
    headers.removeWhere((key, _) => key.toLowerCase() == lower);
  }

  static String? _findHeaderValueCaseInsensitive(
    Map<String, dynamic> headers,
    String targetName,
  ) {
    final lower = targetName.toLowerCase();
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == lower) {
        return entry.value?.toString();
      }
    }
    return null;
  }

  static AppException _mapError(Object error) {
    if (error is AppException) return error;
    if (error is DioException) {
      if (error.error is AppException) {
        return error.error! as AppException;
      }
      return ErrorMapper.fromDioException(error);
    }
    return const ServerException(
      message: 'An unexpected network client error occurred.',
      code: 'client_error',
    );
  }

  void _configureInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final Uri baseUri;
          try {
            baseUri = EndpointPolicy.validateBaseUrl(_config.apiBaseUrl);
            EndpointPolicy.validateRequestDestination(
              baseUri: baseUri,
              rawPath: options.path,
            );
            if (!EndpointPolicy.isAllowedResolvedUri(
              baseUri: baseUri,
              resolvedUri: options.uri,
            )) {
              throw const ValidationException(
                message:
                    'Outgoing request destination escapes configured API origin or /api/v1 prefix.',
                code: 'external_url_rejected',
              );
            }
          } on AppException catch (error) {
            // S-01: Reject external/invalid destinations BEFORE reading tokens or
            // attaching Authorization headers.
            _removeHeaderCaseInsensitive(options.headers, 'Authorization');
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.unknown,
                error: error,
              ),
            );
            return;
          }

          final policy = EndpointPolicy.resolve(
            method: options.method,
            path: options.path,
          );

          options.headers['X-Request-Id'] ??= idGenerator.generateRequestId();

          // H-01: X-App-Variant must ONLY be sent on POST /auth/login.
          _removeHeaderCaseInsensitive(options.headers, 'X-App-Variant');
          if (policy.includeAppVariant) {
            options.headers['X-App-Variant'] = _config.appVariant;
          }

          // H-04: Authorization must be omitted from public endpoints (/health,
          // /auth/login, /auth/refresh) and injected cleanly for auth endpoints.
          _removeHeaderCaseInsensitive(options.headers, 'Authorization');
          if (policy.requiresAuth) {
            try {
              final tokens = await storage.readTokens();
              if (options.extra['_retriedAfterRefresh'] == true &&
                  (tokens == null || tokens.accessToken.isEmpty)) {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.unknown,
                    error: const UnauthorizedException(
                      message: 'Session was cleared before retry could execute.',
                      code: 'session_invalidated',
                    ),
                  ),
                );
                return;
              }
              if (tokens != null && tokens.accessToken.isNotEmpty) {
                options.headers['Authorization'] =
                    'Bearer ${tokens.accessToken}';
              }
            } catch (error) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.unknown,
                  error: error is AppException
                      ? error
                      : const StorageException(),
                ),
              );
              return;
            }
          }

          // H-04: Idempotency-Key is mandatory UUID on the 4 documented mutations
          // and must NEVER be attached on unrelated requests.
          final existingKey = _findHeaderValueCaseInsensitive(
            options.headers,
            'Idempotency-Key',
          );
          _removeHeaderCaseInsensitive(options.headers, 'Idempotency-Key');
          if (policy.requiresIdempotencyKey) {
            if (existingKey == null || existingKey.trim().isEmpty) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.unknown,
                  error: ValidationException(
                    message:
                        'Idempotency-Key (UUID) is required for ${policy.normalizedMethod} ${policy.normalizedPath}.',
                    code: 'missing_idempotency_key',
                  ),
                ),
              );
              return;
            }
            if (!EndpointPolicy.isValidUuid(existingKey)) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.unknown,
                  error: const ValidationException(
                    message: 'Idempotency-Key must be a valid UUID string.',
                    code: 'invalid_idempotency_key',
                  ),
                ),
              );
              return;
            }
            options.headers['Idempotency-Key'] = existingKey.trim();
          }

          logger.debug(
            'API',
            'Request ${options.method} ${options.path}',
            <String, Object?>{
              'request_id': options.headers['X-Request-Id'],
              'has_idempotency_key':
                  options.headers.containsKey('Idempotency-Key'),
              'has_app_variant': options.headers.containsKey('X-App-Variant'),
            },
          );

          handler.next(options);
        },
        onResponse: (response, handler) {
          connectivityMonitor?.reportBackendReachability(
            BackendReachabilityStatus.reachable,
          );
          logger.debug(
            'API',
            'Response ${response.statusCode} ${response.requestOptions.path}',
          );
          handler.next(response);
        },
        onError: (error, handler) async {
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

          final policy = EndpointPolicy.resolve(
            method: error.requestOptions.method,
            path: error.requestOptions.path,
          );

          final isRetryExplicitlyDisabled =
              error.requestOptions.extra['allowRetryAfterAuthRefresh'] == false;
          final alreadyRetried =
              error.requestOptions.extra['_retriedAfterRefresh'] == true;
          final isEligibleForRefreshRetry = error.response?.statusCode == 401 &&
              policy.requiresAuth &&
              policy.retryAfterAuthRefresh &&
              !isRetryExplicitlyDisabled &&
              !alreadyRetried &&
              tokenRefresher != null;

          if (isEligibleForRefreshRetry) {
            final refresher = tokenRefresher!;
            final generationAtStart = refresher.sessionGeneration;

            final TokenData nextTokens;
            try {
              nextTokens = await refresher.refreshSerialized();
            } catch (refreshError) {
              // H-02: Preserve refresh network/timeout/storage failures rather
              // than falling back to the stale 401 DioException.
              final mapped = _mapError(refreshError);
              logger.warning(
                'API',
                'Token refresh failed before retrying ${error.requestOptions.method} ${error.requestOptions.path}',
                <String, Object?>{
                  'code': mapped.code,
                  'statusCode': mapped.statusCode,
                },
              );
              handler.reject(
                DioException(
                  requestOptions: error.requestOptions,
                  type: DioExceptionType.unknown,
                  error: mapped,
                ),
              );
              return;
            }

            // H-03: Never retry if the session was logged out while refreshing.
            if (refresher.sessionGeneration != generationAtStart) {
              handler.reject(
                DioException(
                  requestOptions: error.requestOptions,
                  type: DioExceptionType.unknown,
                  error: const UnauthorizedException(
                    message: 'Session was invalidated during token refresh.',
                    code: 'session_invalidated',
                  ),
                ),
              );
              return;
            }

            final retryOptions = error.requestOptions;
            retryOptions.extra['_retriedAfterRefresh'] = true;
            retryOptions.headers['Authorization'] =
                'Bearer ${nextTokens.accessToken}';

            try {
              final response = await _dio.fetch<dynamic>(retryOptions);
              handler.resolve(response);
              return;
            } on DioException catch (retryError) {
              handler.reject(retryError);
              return;
            } catch (_) {
              handler.reject(
                DioException(
                  requestOptions: retryOptions,
                  type: DioExceptionType.unknown,
                  error: const ServerException(
                    message: 'Retry after token refresh failed unexpectedly.',
                    code: 'retry_failed',
                  ),
                ),
              );
              return;
            }
          }

          logger.warning(
            'API',
            'HTTP error on ${error.requestOptions.method} ${error.requestOptions.path}',
            <String, Object?>{
              'status': error.response?.statusCode,
              'type': error.type.name,
            },
          );
          handler.next(error);
        },
      ),
    );
  }

  /// Executes a typed request governed by centralized [EndpointPolicy] rules
  /// and maps failures cleanly to [AppException].
  ///
  /// Non-idempotent requests are NEVER auto-retried after HTTP 5xx, timeouts,
  /// or authentication failures.
  Future<T> request<T>(
    String path, {
    required String method,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    String? idempotencyKey,
    bool? allowRetryAfterAuthRefresh,
    CancelToken? cancelToken,
    required T Function(Object? responseData) parser,
  }) async {
    // S-01: Validate configured API origin + /api/v1 prefix and reject
    // non-relative / external / suspicious paths before any transport or auth.
    final baseUri = EndpointPolicy.validateBaseUrl(_config.apiBaseUrl);
    final resolvedUri = EndpointPolicy.validateRequestDestination(
      baseUri: baseUri,
      rawPath: path,
    );
    final targetPath = EndpointPolicy.extractCanonicalRelativeTarget(
      baseUri: baseUri,
      resolvedUri: resolvedUri,
    );

    final policy = EndpointPolicy.resolve(method: method, path: targetPath);

    final sanitizedHeaders = <String, dynamic>{...?headers};
    final candidateKey = idempotencyKey ??
        _findHeaderValueCaseInsensitive(sanitizedHeaders, 'Idempotency-Key');

    _removeHeaderCaseInsensitive(sanitizedHeaders, 'Idempotency-Key');
    _removeHeaderCaseInsensitive(sanitizedHeaders, 'Authorization');
    _removeHeaderCaseInsensitive(sanitizedHeaders, 'X-App-Variant');

    if (policy.requiresIdempotencyKey) {
      if (candidateKey == null || candidateKey.trim().isEmpty) {
        throw ValidationException(
          message:
              'Idempotency-Key (UUID) is required for ${policy.normalizedMethod} ${policy.normalizedPath}.',
          code: 'missing_idempotency_key',
        );
      }
      if (!EndpointPolicy.isValidUuid(candidateKey)) {
        throw const ValidationException(
          message: 'Idempotency-Key must be a valid UUID string.',
          code: 'invalid_idempotency_key',
        );
      }
      sanitizedHeaders['Idempotency-Key'] = candidateKey.trim();
    }

    try {
      final response = await _dio.request<Object?>(
        targetPath,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(
          method: policy.normalizedMethod,
          headers: sanitizedHeaders,
          extra: <String, Object?>{
            'allowRetryAfterAuthRefresh': ?allowRetryAfterAuthRefresh,
          },
        ),
      );
      return parser(response.data);
    } on DioException catch (error) {
      if (error.error is AppException) {
        throw error.error! as AppException;
      }
      throw ErrorMapper.fromDioException(error);
    }
  }
}
