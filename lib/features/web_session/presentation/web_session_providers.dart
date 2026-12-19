import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/core_providers.dart';
import '../data/web_session_launcher.dart';
import '../data/web_session_repository.dart';

final webSessionRepositoryProvider = Provider<WebSessionRepository>((ref) {
  return ApiWebSessionRepository(
    apiClient: ref.watch(apiClientProvider),
  );
});

final webSessionUrlLauncherProvider = Provider<WebSessionUrlLauncher>((ref) {
  return defaultWebSessionUrlLauncher;
});

final webSessionHandoffServiceProvider = Provider<WebSessionHandoffService>((ref) {
  return WebSessionHandoffService(
    repository: ref.watch(webSessionRepositoryProvider),
    urlLauncher: ref.watch(webSessionUrlLauncherProvider),
  );
});
