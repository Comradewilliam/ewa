/// Defensive model for items returned by `GET /api/v1/notifications`
/// using the unified `records / total / next_cursor` envelope.
class AppNotificationSummary {
  const AppNotificationSummary({
    this.id,
    this.title,
    this.message,
    this.type,
    this.isRead = false,
    this.readAtRaw,
    this.createdAt,
    this.createdAtRaw,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> _knownKeys = <String>{
    'id',
    'title',
    'subject',
    'message',
    'body',
    'type',
    'category',
    'read_at',
    'is_read',
    'created_at',
  };

  final String? id;
  final String? title;
  final String? message;
  final String? type;
  final bool isRead;
  final String? readAtRaw;
  final DateTime? createdAt;
  final String? createdAtRaw;
  final Map<String, Object?> extra;

  factory AppNotificationSummary.fromJson(Map<String, dynamic> json) {
    final rawReadAt = _firstNonEmptyString(<Object?>[json['read_at']]);
    final rawCreated = _firstNonEmptyString(<Object?>[json['created_at']]);
    final isRead = rawReadAt != null || _parseBool(json['is_read']);

    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }

    return AppNotificationSummary(
      id: _firstNonEmptyString(<Object?>[json['id']]),
      title: _firstNonEmptyString(<Object?>[json['title'], json['subject']]),
      message: _firstNonEmptyString(<Object?>[json['message'], json['body']]),
      type: _firstNonEmptyString(<Object?>[json['type'], json['category']]),
      isRead: isRead,
      readAtRaw: rawReadAt,
      createdAt: rawCreated != null ? DateTime.tryParse(rawCreated) : null,
      createdAtRaw: rawCreated,
      extra: Map<String, Object?>.unmodifiable(extraFields),
    );
  }

  static String? _firstNonEmptyString(List<Object?> candidates) {
    for (final candidate in candidates) {
      if (candidate == null || candidate is Map || candidate is List) continue;
      final trimmed = candidate.toString().trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  static bool _parseBool(Object? raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      return lower == 'true' || lower == '1' || lower == 'yes';
    }
    return false;
  }
}

/// Request payload for `POST /api/v1/devices/push-token`.
///
/// Security: [toString] strictly redacts [token] so push tokens never leak.
class PushTokenRegistrationRequest {
  const PushTokenRegistrationRequest({
    required this.token,
    this.enabled = true,
  });

  final String token;
  final bool enabled;

  Map<String, Object?> toJson() => <String, Object?>{
        'token': token.trim(),
        'enabled': enabled,
      };

  @override
  String toString() =>
      'PushTokenRegistrationRequest(enabled: $enabled, token: [REDACTED])';
}

/// Verified live response for `POST /api/v1/devices/push-token` (`{"registered": true}`).
class PushTokenRegistrationResult {
  const PushTokenRegistrationResult({required this.registered});

  final bool registered;

  factory PushTokenRegistrationResult.fromJson(Map<String, dynamic> json) {
    final raw = json['registered'];
    final isRegistered = raw is bool
        ? raw
        : (raw is num ? raw != 0 : raw?.toString().toLowerCase() == 'true');
    return PushTokenRegistrationResult(registered: isRegistered);
  }
}

/// Injectable platform push token provider.
///
/// Returns `null` until Firebase/FCM (`google-services.json`) is provisioned.
abstract class PushTokenProvider {
  Future<String?> getDevicePushToken();
}

class UnprovisionedPushTokenProvider implements PushTokenProvider {
  const UnprovisionedPushTokenProvider();

  @override
  Future<String?> getDevicePushToken() async => null;
}
