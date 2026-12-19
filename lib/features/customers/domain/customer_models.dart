/// Defensive read-only model for items returned by `GET /api/v1/customers`
/// using the unified `records / total / next_cursor / applied_filters` envelope.
class CustomerSummary {
  const CustomerSummary({
    this.id,
    this.name,
    this.phone,
    this.email,
    this.updatedAt,
    this.updatedAtRaw,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> _knownKeys = <String>{
    'id',
    'name',
    'full_name',
    'customer_name',
    'phone',
    'customer_phone',
    'email',
    'updated_at',
    'created_at',
  };

  final String? id;
  final String? name;
  final String? phone;
  final String? email;
  final DateTime? updatedAt;
  final String? updatedAtRaw;
  final Map<String, Object?> extra;

  factory CustomerSummary.fromJson(Map<String, dynamic> json) {
    final rawUpdated = _firstNonEmptyString(<Object?>[
      json['updated_at'],
      json['created_at'],
    ]);

    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }

    return CustomerSummary(
      id: _firstNonEmptyString(<Object?>[json['id']]),
      name: _firstNonEmptyString(<Object?>[
        json['name'],
        json['full_name'],
        json['customer_name'],
      ]),
      phone: _firstNonEmptyString(<Object?>[
        json['phone'],
        json['customer_phone'],
      ]),
      email: _firstNonEmptyString(<Object?>[json['email']]),
      updatedAt: rawUpdated != null ? DateTime.tryParse(rawUpdated) : null,
      updatedAtRaw: rawUpdated,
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
}
