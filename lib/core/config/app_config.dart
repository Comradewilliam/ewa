import 'app_environment.dart';

/// Immutable application configuration separated cleanly by environment.
///
/// No production credentials, tokens, or unverified endpoints are embedded.
class AppConfig {
  const AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.appVariant,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.sendTimeout,
    required this.enableDebugLogging,
  });

  /// Official production `/api/v1` base URL documented in `ewarrant-openapi.yaml`.
  static const String documentedProductionBaseUrl = 'https://ewarrant.co.tz/api/v1';

  /// Default app variant header documented in `LoginRequest` (`ewarrant` | `sasiws`).
  static const String defaultAppVariant = 'ewarrant';

  final AppEnvironment environment;
  final String apiBaseUrl;
  final String appVariant;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
  final bool enableDebugLogging;

  /// Builds configuration from compile-time `--dart-define` values.
  ///
  /// Defaults to the documented official Production `/api/v1` endpoint
  /// (`https://ewarrant.co.tz/api/v1`) unless overridden via `EWARRANT_ENV` or
  /// `EWARRANT_API_BASE_URL`.
  factory AppConfig.fromEnvironment() {
    const envRaw = String.fromEnvironment(
      'EWARRANT_ENV',
      defaultValue: 'production',
    );
    const customBaseUrl = String.fromEnvironment('EWARRANT_API_BASE_URL');
    const appVariantRaw = String.fromEnvironment(
      'EWARRANT_APP_VARIANT',
      defaultValue: defaultAppVariant,
    );

    final environment = AppEnvironment.fromName(envRaw);
    final resolvedBaseUrl = _resolveBaseUrl(
      environment: environment,
      overrideUrl: customBaseUrl,
    );

    return AppConfig(
      environment: environment,
      apiBaseUrl: resolvedBaseUrl,
      appVariant: appVariantRaw.isEmpty ? defaultAppVariant : appVariantRaw,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      enableDebugLogging: environment != AppEnvironment.production,
    );
  }

  /// Whether a real API base URL is configured for the current environment.
  bool get hasConfiguredBaseUrl => apiBaseUrl.trim().isNotEmpty;

  /// Staging URL must be explicitly provisioned by the client before write tests.
  bool get isProductionEnvironment => environment == AppEnvironment.production;

  static String _resolveBaseUrl({
    required AppEnvironment environment,
    required String overrideUrl,
  }) {
    final trimmed = overrideUrl.trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    return switch (environment) {
      AppEnvironment.production => documentedProductionBaseUrl,
      // Staging and development base URLs remain unset until client provisions staging.
      AppEnvironment.staging => '',
      AppEnvironment.development => '',
    };
  }
}
