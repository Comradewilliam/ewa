/// Verified live `SCH-01` model for `GET /api/v1/support/conversations`
/// (`records` + `next_cursor`).
class SupportConversationSummary {
  const SupportConversationSummary({
    this.id,
    this.businessId,
    this.subject,
    this.category,
    this.priority,
    this.status,
    this.lastMessageAt,
    this.resolvedAt,
    this.closedAt,
    this.createdAt,
    this.updatedAt,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> _knownKeys = <String>{
    'id',
    'business_id',
    'subject',
    'category',
    'priority',
    'status',
    'last_message_at',
    'resolved_at',
    'closed_at',
    'created_at',
    'updated_at',
  };

  final String? id;
  final String? businessId;
  final String? subject;
  final String? category;
  final String? priority;
  final String? status;
  final String? lastMessageAt;
  final String? resolvedAt;
  final String? closedAt;
  final String? createdAt;
  final String? updatedAt;
  final Map<String, Object?> extra;

  factory SupportConversationSummary.fromJson(Map<String, dynamic> json) {
    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }
    return SupportConversationSummary(
      id: _str(json['id']),
      businessId: _str(json['business_id']),
      subject: _str(json['subject']),
      category: _str(json['category']),
      priority: _str(json['priority']),
      status: _str(json['status']),
      lastMessageAt: _str(json['last_message_at']),
      resolvedAt: _str(json['resolved_at']),
      closedAt: _str(json['closed_at']),
      createdAt: _str(json['created_at']),
      updatedAt: _str(json['updated_at']),
      extra: Map<String, Object?>.unmodifiable(extraFields),
    );
  }

  static String? _str(Object? v) {
    if (v == null || v is Map || v is List) return null;
    final t = v.toString().trim();
    return t.isEmpty ? null : t;
  }
}
