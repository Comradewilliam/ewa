import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/web_session_models.dart';
import 'web_session_repository.dart';

/// Injectable browser launcher for one-time web-session handoffs.
///
/// Production uses `LaunchMode.inAppBrowserView` (Android Chrome Custom Tabs)
/// and never embeds a WebView or copies cookies into Dart.
typedef WebSessionUrlLauncher = Future<bool> Function(Uri uri);

Future<bool> defaultWebSessionUrlLauncher(Uri uri) {
  return launchUrl(
    uri,
    mode: LaunchMode.inAppBrowserView,
  );
}

/// Orchestrates fresh, single-use web-session creation and strict Custom Tabs
/// launch without caching, persisting, or logging the one-time handoff URL.
class WebSessionHandoffService {
  WebSessionHandoffService({
    required this.repository,
    required this.urlLauncher,
  });

  final WebSessionRepository repository;
  final WebSessionUrlLauncher urlLauncher;

  /// Requests a fresh 120-second single-use handoff link for [module] and opens
  /// it immediately in Android Chrome Custom Tabs (`LaunchMode.inAppBrowserView`).
  Future<void> openModule({
    required String module,
    String? resource,
  }) async {
    final handoff = await repository.createWebSession(
      module: module,
      resource: resource,
    );

    // Re-validate defensively before handing off to platform browser.
    final safeUri = WebSessionUrlValidator.validateUri(handoff.validatedUri);

    final bool launched;
    try {
      launched = await urlLauncher(safeUri);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const ServerException(
        message:
            'Unable to open the eWarrant web portal in your browser. Please try again.',
        code: 'web_session_launch_failed',
      );
    }

    if (!launched) {
      throw const ServerException(
        message:
            'Could not launch the browser for eWarrant web portal. Please check your browser app and retry.',
        code: 'web_session_launch_rejected',
      );
    }
  }
}
