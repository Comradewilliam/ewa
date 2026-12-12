/// Supported runtime environments for the eWarrant mobile application.
enum AppEnvironment {
  development,
  staging,
  production;

  /// Parses an environment name from `--dart-define=EWARRANT_ENV=...`.
  static AppEnvironment fromName(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'prod':
      case 'production':
        return AppEnvironment.production;
      case 'staging':
      case 'stage':
        return AppEnvironment.staging;
      case 'dev':
      case 'development':
      default:
        return AppEnvironment.development;
    }
  }

  /// Human-readable label shown in non-production diagnostics.
  String get label => switch (this) {
        AppEnvironment.development => 'Development',
        AppEnvironment.staging => 'Staging',
        AppEnvironment.production => 'Production',
      };
}
