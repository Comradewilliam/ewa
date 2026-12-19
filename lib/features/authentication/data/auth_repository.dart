import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/network/connectivity_monitor.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/endpoint_policy.dart';
import '../../../core/network/idempotency_key_generator.dart';
import '../../../core/security/app_logger.dart';
import '../../../shared/models/api_envelopes.dart';
import '../domain/auth_models.dart';

typedef RemoteLogoutExecutor = Future<void> Function(String accessToken);

/// Repository contract for the documented eWarrant mobile authentication and
/// user/business context endpoints (`ewarrant-openapi.yaml`).
abstract class AuthRepository {
  Future<AuthData> login(LoginRequest request);
  Future<UserContext> fetchContext();
  Future<UserContext> fetchMe();
  Future<UserContext> updateActiveStore({int? storeId, bool allStores = false});
  Future<void> logoutRemote(String accessToken);
}

/// Isolated redirect-safe executor for `POST /auth/logout`.
///
/// Uses a captured session credential independently of [ApiClient]'s request
/// interceptor so local session invalidation can occur immediately before the
/// network revocation call without permitting stale tokens to be reused later.
class DioAuthLogoutExecutor {
  DioAuthLogoutExecutor({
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

  Future<void> call(String accessToken) async {
    final baseUri = EndpointPolicy.validateBaseUrl(_config.apiBaseUrl);
    final policy = EndpointPolicy.resolve(
      method: 'POST',
      path: '/auth/logout',
    );
    EndpointPolicy.validateRequestDestination(
      baseUri: baseUri,
      rawPath: policy.normalizedPath,
    );
    assert(policy.requiresAuth);
    assert(!policy.includeAppVariant);
    assert(!policy.requiresIdempotencyKey);

    try {
      final response = await _dio.post<Object?>(
        policy.normalizedPath,
        options: Options(
          followRedirects: false,
          maxRedirects: 0,
          headers: <String, Object?>{
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'X-Request-Id': idGenerator.generateRequestId(),
            'Authorization': 'Bearer $accessToken',
          },
        ),
      );

      final status = response.statusCode;
      if (status != null && status >= 300 && status < 400) {
        final location = response.headers.value('location');
        if (location != null && location.trim().isNotEmpty) {
          EndpointPolicy.validateRedirectLocation(
            baseUri: baseUri,
            requestUri: response.requestOptions.uri,
            location: location,
          );
        }
        throw ValidationException(
          message:
              'Unexpected HTTP $status redirect on POST /auth/logout rejected.',
          code: 'unexpected_redirect_rejected',
          statusCode: status,
        );
      }

      connectivityMonitor?.reportBackendReachability(
        BackendReachabilityStatus.reachable,
      );
    } on DioException catch (error) {
      final response = error.response;
      final status = response?.statusCode;
      if (response != null && status != null && status >= 300 && status < 400) {
        final location = response.headers.value('location');
        if (location != null && location.trim().isNotEmpty) {
          EndpointPolicy.validateRedirectLocation(
            baseUri: baseUri,
            requestUri: response.requestOptions.uri,
            location: location,
          );
        }
        throw ValidationException(
          message:
              'Unexpected HTTP $status redirect on POST /auth/logout rejected.',
          code: 'unexpected_redirect_rejected',
          statusCode: status,
        );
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
        'AUTH_LOGOUT',
        'Remote logout revocation failed',
        <String, Object?>{
          'status': status,
          'type': error.type.name,
        },
      );

      if (error.error is AppException) {
        throw error.error! as AppException;
      }
      throw ErrorMapper.fromDioException(error);
    }
  }
}

/// Production API implementation backed by [ApiClient] and [DioAuthLogoutExecutor].
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({
    required this.apiClient,
    required this.remoteLogoutExecutor,
  });

  final ApiClient apiClient;
  final RemoteLogoutExecutor remoteLogoutExecutor;

  @override
  Future<AuthData> login(LoginRequest request) {
    return apiClient.request<AuthData>(
      '/auth/login',
      method: 'POST',
      data: request.toJson(),
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException('Missing SuccessEnvelope map for /auth/login.');
        }
        final envelope = SuccessEnvelope.fromJson<AuthData>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException('Missing AuthData object in login response.');
            }
            return AuthData.fromJson(Map<String, dynamic>.from(data));
          },
        );
        return envelope.data;
      },
    );
  }

  @override
  Future<UserContext> fetchContext() => _fetchUserContext('/context');

  @override
  Future<UserContext> fetchMe() => _fetchUserContext('/me');

  Future<UserContext> _fetchUserContext(String endpointPath) {
    return apiClient.request<UserContext>(
      endpointPath,
      method: 'GET',
      parser: (raw) {
        if (raw is! Map) {
          throw FormatException('Missing SuccessEnvelope map for $endpointPath.');
        }
        final envelope = SuccessEnvelope.fromJson<UserContext>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException('Missing Context data object.');
            }
            return UserContext.fromJson(Map<String, dynamic>.from(data));
          },
        );
        return envelope.data;
      },
    );
  }

  @override
  Future<UserContext> updateActiveStore({
    int? storeId,
    bool allStores = false,
  }) {
    final payload = <String, Object?>{
      'store_id': allStores ? 'all' : storeId,
    };
    return apiClient.request<UserContext>(
      '/context/store',
      method: 'PUT',
      data: payload,
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException(
            'Missing SuccessEnvelope map for PUT /context/store.',
          );
        }
        final envelope = SuccessEnvelope.fromJson<UserContext>(
          Map<String, dynamic>.from(raw),
          (data) {
            if (data is! Map) {
              throw const FormatException(
                'Missing Context data object in PUT /context/store response.',
              );
            }
            return UserContext.fromJson(Map<String, dynamic>.from(data));
          },
        );
        return envelope.data;
      },
    );
  }

  @override
  Future<void> logoutRemote(String accessToken) {
    return remoteLogoutExecutor(accessToken);
  }
}
