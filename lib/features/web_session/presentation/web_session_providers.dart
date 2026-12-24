import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/core_providers.dart';
import '../../../core/errors/app_exception.dart';
import '../data/web_session_launcher.dart';
import '../data/web_session_repository.dart';
import '../domain/web_session_models.dart';
import 'in_app_portal_screen.dart';

/// Injectable presentation hook for opening validated single-use web-session
/// handoffs inside [InAppPortalScreen].
typedef InAppPortalPresenter = Future<void> Function(
  BuildContext context, {
  required String title,
  required Uri validatedUri,
  required String module,
  String? resource,
});

Future<void> defaultInAppPortalPresenter(
  BuildContext context, {
  required String title,
  required Uri validatedUri,
  required String module,
  String? resource,
}) async {
  final safeUri = WebSessionUrlValidator.validateUri(validatedUri);
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => InAppPortalScreen(
        title: title,
        initialUri: safeUri,
        moduleKey: module,
        resourceUuid: resource,
      ),
    ),
  );
}

/// Orchestrates fresh single-use `POST /api/v1/auth/web-session` handoff
/// creation and opens it directly inside [InAppPortalScreen] without leaving
/// the native application.
class InAppPortalHandoffService {
  const InAppPortalHandoffService({
    required this.repository,
    required this.presenter,
  });

  final WebSessionRepository repository;
  final InAppPortalPresenter presenter;

  Future<void> openModule(
    BuildContext context, {
    required String module,
    required String title,
    String? resource,
  }) async {
    final handoff = await repository.createWebSession(
      module: module,
      resource: resource,
    );
    final safeUri = WebSessionUrlValidator.validateUri(handoff.validatedUri);
    if (!context.mounted) return;
    try {
      await presenter(
        context,
        title: title,
        validatedUri: safeUri,
        module: module,
        resource: resource,
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw ServerException(
        message: 'Unable to open $title right now. Please try again.',
        code: 'in_app_portal_open_failed',
      );
    }
  }
}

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

final inAppPortalSurfaceBuilderProvider =
    Provider<InAppPortalSurfaceBuilder?>((ref) => null);

final inAppPortalPresenterProvider = Provider<InAppPortalPresenter>((ref) {
  return defaultInAppPortalPresenter;
});

final inAppPortalHandoffServiceProvider =
    Provider<InAppPortalHandoffService>((ref) {
  return InAppPortalHandoffService(
    repository: ref.watch(webSessionRepositoryProvider),
    presenter: ref.watch(inAppPortalPresenterProvider),
  );
});
