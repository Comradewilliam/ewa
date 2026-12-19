/// Defensive read-only model for `GET /api/v1/returns` (`records` + `next_cursor`).
class ProductReturnSummary {
  const ProductReturnSummary({
    this.id,
    this.reference,
    this.customerName,
    this.productName,
    this.reason,
    this.status,
    this.createdAtRaw,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> _knownKeys = <String>{
    'id',
    'reference',
    'return_number',
    'number',
    'customer_name',
    'product_name',
    'reason',
    'status',
    'created_at',
  };

  final String? id;
  final String? reference;
  final String? customerName;
  final String? productName;
  final String? reason;
  final String? status;
  final String? createdAtRaw;
  final Map<String, Object?> extra;

  factory ProductReturnSummary.fromJson(Map<String, dynamic> json) {
    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }
    return ProductReturnSummary(
      id: _str(json['id']),
      reference: _firstStr(<Object?>[
        json['reference'],
        json['return_number'],
        json['number'],
      ]),
      customerName: _str(json['customer_name']),
      productName: _str(json['product_name']),
      reason: _str(json['reason']),
      status: _str(json['status']),
      createdAtRaw: _str(json['created_at']),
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
