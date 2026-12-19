/// Defensive read-only model for `GET /api/v1/sms/campaigns` (`records` + `next_cursor`).
class SmsCampaignSummary {
  const SmsCampaignSummary({
    this.id,
    this.title,
    this.message,
    this.recipientCount,
    this.status,
    this.createdAtRaw,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> _knownKeys = <String>{
    'id',
    'title',
    'name',
    'message',
    'body',
    'recipient_count',
    'recipients_count',
    'status',
    'created_at',
    'sent_at',
  };

  final String? id;
  final String? title;
  final String? message;
  final int? recipientCount;
  final String? status;
  final String? createdAtRaw;
  final Map<String, Object?> extra;

  factory SmsCampaignSummary.fromJson(Map<String, dynamic> json) {
    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }
    final rawCount = json['recipient_count'] ?? json['recipients_count'];
    return SmsCampaignSummary(
      id: _str(json['id']),
      title: _firstStr(<Object?>[json['title'], json['name']]),
      message: _firstStr(<Object?>[json['message'], json['body']]),
      recipientCount: rawCount is num
          ? rawCount.toInt()
          : int.tryParse(rawCount?.toString().trim() ?? ''),
      status: _str(json['status']),
      createdAtRaw: _firstStr(<Object?>[json['sent_at'], json['created_at']]),
      extra: Map<String, Object?>.unmodifiable(extraFields),
    );
  }

  static String? _str(Object? v) {
    if (v == null || v is Map || v is List) return null;
    final t = v.toString().trim();
    return t.isEmpty ? null : t;
  }

  static String? _firstStr(List<Object?> list) {
    for (final v in list) {
      final s = _str(v);
      if (s != null) return s;
    }
    return null;
  }
}
