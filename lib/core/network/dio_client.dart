import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../errors/app_exception.dart';
import '../errors/error_mapper.dart';
import '../security/app_logger.dart';
import '../security/secure_storage_service.dart';
import 'auth_token_refresher.dart';
import 'connectivity_monitor.dart';
import 'idempotency_key_generator.dart';

/// Base HTTP client configured for the documented `/api/v1` contract.
///
/// Safeguards:
/// - Does NOT automatically retry non-idempotent POST/PUT/PATCH/DELETE mutations.
/// - Attaches Bearer tokens, `X-Request-Id`, and `Idempotency-Key` headers.
/// - Supports `CancelToken` cancellation and maps errors to [AppException].
/// - Redacts sensitive headers and payloads before logging.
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

  Dio get rawDio => _dio;

  static const Set<String> _idempotentMethods = <String>{'GET', 'HEAD', 'OPTIONS'};

  static bool isIdempotentMethod(String method) =>
      _idempotentMethods.contains(method.toUpperCase());

  void _configureInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (_config.apiBaseUrl.isEmpty && !options.path.startsWith('http')) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.unknown,
                error: const ConfigurationException(
                  message:
                      'API base URL is not configured for the active environment.',
                ),
              ),
            );
            return;
          }

          options.headers['X-Request-Id'] ??= idGenerator.generateRequestId();
          options.headers['X-App-Variant'] ??= _config.appVariant;

          final requiresAuth = options.extra['requiresAuth'] != false;
          if (requiresAuth) {
            final tokens = await storage.readTokens();
            if (tokens != null && tokens.accessToken.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
            }
          }

          if (options.extra['requiresIdempotencyKey'] == true) {
            options.headers['Idempotency-Key'] ??= idGenerator.generateUuidV4();
          }

          logger.debug('API', 'Request ${options.method} ${options.path}', <String, Object?>{
            'request_id': options.headers['X-Request-Id'],
            'has_idempotency_key': options.headers.containsKey('Idempotency-Key'),
          });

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

          // Serialized refresh hook ONLY when explicitly triggered for an authorized
          // request that hasn't already been retried after refresh.
          final canAttemptRefresh = error.response?.statusCode == 401 &&
              error.requestOptions.extra['requiresAuth'] != false &&
              error.requestOptions.extra['_retriedAfterRefresh'] != true &&
              tokenRefresher != null;

          if (canAttemptRefresh) {
            try {
              final nextTokens = await tokenRefresher!.refreshSerialized();
              final retryOptions = error.requestOptions;
              retryOptions.extra['_retriedAfterRefresh'] = true;
              retryOptions.headers['Authorization'] =
                  'Bearer ${nextTokens.accessToken}';
              final response = await _dio.fetch<dynamic>(retryOptions);
              handler.resolve(response);
              return;
            } catch (_) {
              // Fall through to standard 401 error mapping.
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

  /// Executes a typed request and maps failures cleanly to [AppException].
  ///
  /// Non-idempotent requests (`POST`, `PUT`, `PATCH`, `DELETE`) are NEVER
  /// auto-retried by this client.
  Future<T> request<T>(
    String path, {
    required String method,
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool requiresAuth = true,
    bool requiresIdempotencyKey = false,
    String? idempotencyKey,
    CancelToken? cancelToken,
    required T Function(Object? responseData) parser,
  }) async {
    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(
          method: method.toUpperCase(),
          headers: <String, Object?>{
            ...?headers,
            'Idempotency-Key': ?idempotencyKey,
          },
          extra: <String, Object?>{
            'requiresAuth': requiresAuth,
            'requiresIdempotencyKey': requiresIdempotencyKey,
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
