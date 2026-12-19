/// Business subscription and entitlement status returned by
/// `GET /api/v1/subscriptions/status`.
class SubscriptionStatusData {
  const SubscriptionStatusData({
    required this.active,
    this.endsAt,
    this.features = const <String>[],
  });

  final bool active;
  final String? endsAt;
  final List<String> features;

  factory SubscriptionStatusData.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final parsedFeatures = <String>[];
    if (rawFeatures is List) {
      for (final item in rawFeatures) {
        final text = item?.toString().trim() ?? '';
        if (text.isNotEmpty) parsedFeatures.add(text);
      }
    }
    final rawEndsAt = json['ends_at']?.toString().trim();
    return SubscriptionStatusData(
      active: _parseBool(json['active']),
      endsAt: rawEndsAt != null && rawEndsAt.isNotEmpty ? rawEndsAt : null,
      features: List<String>.unmodifiable(parsedFeatures),
    );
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
