import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/domain/auth_models.dart';
import '../../shared/models/api_envelopes.dart';
import '../network/auth_token_refresher.dart';
import '../network/connectivity_monitor.dart';
import '../network/dio_client.dart';
import '../network/idempotency_key_generator.dart';
import '../security/app_logger.dart';
import '../security/secure_storage_service.dart';
import 'app_config.dart';

typedef AuthContextFetcher = Future<UserContext> Function();
typedef Clock = DateTime Function();

final clockProvider = Provider<Clock>((ref) {
  return () => DateTime.now().toUtc();
});

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

final appLoggerProvider = Provider<AppLogger>((ref) {
  final config = ref.watch(appConfigProvider);
  return AppLogger(enabled: config.enableDebugLogging);
});

final idempotencyKeyGeneratorProvider = Provider<IdempotencyKeyGenerator>((ref) {
  return IdempotencyKeyGenerator();
});

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return FlutterSecureStorageAdapter();
});

final connectivityMonitorProvider = Provider<ConnectivityMonitor>((ref) {
  final monitor = ConnectivityMonitor();
  ref.onDispose(() {
    monitor.dispose();
  });
  return monitor;
});

final networkStatusStreamProvider =
    StreamProvider<NetworkStatusSnapshot>((ref) async* {
  final monitor = ref.watch(connectivityMonitorProvider);
  yield monitor.current;
  yield* monitor.stream;
});

/// Isolated unauthenticated executor for `POST /auth/refresh`.
final authRefreshExecutorProvider = Provider<TokenRefreshExecutor>((ref) {
  final executor = DioAuthRefreshExecutor(
    config: ref.watch(appConfigProvider),
    logger: ref.watch(appLoggerProvider),
    idGenerator: ref.watch(idempotencyKeyGeneratorProvider),
    connectivityMonitor: ref.watch(connectivityMonitorProvider),
  );
  return executor.call;
});

/// Single shared refresher instance wired into both [apiClientProvider] and
/// `AuthController` for serialized rotation and logout synchronization.
final authTokenRefresherProvider = Provider<AuthTokenRefresher>((ref) {
  return AuthTokenRefresher(
    storage: ref.watch(secureStorageProvider),
    executor: ref.watch(authRefreshExecutorProvider),
  );
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    config: ref.watch(appConfigProvider),
    storage: ref.watch(secureStorageProvider),
    logger: ref.watch(appLoggerProvider),
    idGenerator: ref.watch(idempotencyKeyGeneratorProvider),
    connectivityMonitor: ref.watch(connectivityMonitorProvider),
    tokenRefresher: ref.watch(authTokenRefresherProvider),
  );
});

/// Fetches the authenticated `Context` payload (`GET /context`).
final authContextFetcherProvider = Provider<AuthContextFetcher>((ref) {
  final client = ref.watch(apiClientProvider);
  return () {
    return client.request<UserContext>(
      '/context',
      method: 'GET',
      parser: (raw) {
        if (raw is! Map) {
          throw const FormatException('Missing SuccessEnvelope map for /context.');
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
  };
});
