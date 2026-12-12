import 'dart:developer' as developer;

/// Severity levels for structured application logs.
enum LogLevel {
  debug,
  info,
  warning,
  error,
}

/// Application logger that redacts credentials, tokens, and PII patterns.
class AppLogger {
  AppLogger({
    this.enabled = true,
    this.onLog,
  });

  final bool enabled;
  final void Function(LogLevel level, String message)? onLog;

  static const String _redacted = '[REDACTED]';

  static final RegExp _bearerRegex = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  static final RegExp _jsonSecretRegex = RegExp(
    r'("?(?:access_token|refresh_token|password|token|authorization|x-csrf-token|cookie|set-cookie|secret|api_key)"?\s*[:=]\s*)"?([^",}\s]+)"?',
    caseSensitive: false,
  );

  static final RegExp _phoneRegex = RegExp(r'\b(?:\+?255|0)[67]\d{8}\b');

  /// Redacts sensitive values from log text before emitting.
  static String redact(String input) {
    var sanitized = input.replaceAll(_bearerRegex, 'Bearer $_redacted');
    sanitized = sanitized.replaceAllMapped(
      _jsonSecretRegex,
      (match) => '${match.group(1)}$_redacted',
    );
    sanitized = sanitized.replaceAll(_phoneRegex, '[REDACTED_PHONE]');
    return sanitized;
  }

  /// Redacts sensitive keys inside structured key-value maps.
  static Map<String, Object?> redactMap(Map<String, Object?> data) {
    const sensitiveKeys = <String>{
      'authorization',
      'access_token',
      'refresh_token',
      'password',
      'token',
      'cookie',
      'set-cookie',
      'x-csrf-token',
      'phone',
      'secret',
    };

    return data.map((key, value) {
      if (sensitiveKeys.contains(key.toLowerCase())) {
        return MapEntry(key, _redacted);
      }
      if (value is String) {
        return MapEntry(key, redact(value));
      }
      if (value is Map<String, Object?>) {
        return MapEntry(key, redactMap(value));
      }
      return MapEntry(key, value);
    });
  }

  void debug(String tag, String message, [Map<String, Object?>? context]) =>
      _log(LogLevel.debug, tag, message, context);

  void info(String tag, String message, [Map<String, Object?>? context]) =>
      _log(LogLevel.info, tag, message, context);

  void warning(String tag, String message, [Map<String, Object?>? context]) =>
      _log(LogLevel.warning, tag, message, context);

  void error(
    String tag,
    String message, {
    Object? error,
    Map<String, Object?>? context,
  }) {
    final merged = <String, Object?>{
      ...?context,
      if (error != null) 'error': redact(error.toString()),
    };
    _log(LogLevel.error, tag, message, merged);
  }

  void _log(
    LogLevel level,
    String tag,
    String message,
    Map<String, Object?>? context,
  ) {
    if (!enabled) return;
    final cleanMessage = redact(message);
    final cleanContext =
        context == null || context.isEmpty ? '' : ' ${redactMap(context)}';
    final formatted = '[${level.name.toUpperCase()}][$tag] $cleanMessage$cleanContext';
    if (onLog != null) {
      onLog!(level, formatted);
      return;
    }
    developer.log(formatted, name: 'ewarrant_mobile');
  }
}
