import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../logging/app_logger.dart';
import '../network/connectivity_monitor.dart';
import '../network/dio_client.dart';
import '../network/idempotency_key_generator.dart';
import '../storage/secure_storage_service.dart';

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

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    config: ref.watch(appConfigProvider),
    storage: ref.watch(secureStorageProvider),
    logger: ref.watch(appLoggerProvider),
    idGenerator: ref.watch(idempotencyKeyGeneratorProvider),
    connectivityMonitor: ref.watch(connectivityMonitorProvider),
  );
});
