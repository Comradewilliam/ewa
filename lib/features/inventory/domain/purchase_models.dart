/// Defensive read-only model for `GET /api/v1/purchases` (`records` + `next_cursor`).
class PurchaseSummary {
  const PurchaseSummary({
    this.id,
    this.reference,
    this.supplierName,
    this.status,
    this.totalAmount,
    this.itemsCount,
    this.createdAtRaw,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> cashierSensitiveKeys = <String>{
    'buying_price',
    'purchase_price',
    'cost_price',
    'buying_cost',
    'unit_cost',
    'total_cost',
    'profit',
    'margin',
    'net_profit',
  };

  static const Set<String> _knownKeys = <String>{
    'id',
    'reference',
    'purchase_number',
    'number',
    'supplier_name',
    'supplier',
    'status',
    'total_amount',
    'total',
    'items_count',
    'created_at',
    'purchase_date',
  };

  final String? id;
  final String? reference;
  final String? supplierName;
  final String? status;
  final double? totalAmount;
  final int? itemsCount;
  final String? createdAtRaw;
  final Map<String, Object?> extra;

  /// Recursively strips cost/margin keys and hides [totalAmount] for Cashiers.
  PurchaseSummary redactedForCashier() {
    final sanitizedExtra = extra.isEmpty ? extra : _sanitizeMap(extra);
    return PurchaseSummary(
      id: id,
      reference: reference,
      supplierName: supplierName,
      status: status,
      totalAmount: null,
      itemsCount: itemsCount,
      createdAtRaw: createdAtRaw,
      extra: Map<String, Object?>.unmodifiable(sanitizedExtra),
    );
  }

  static Map<String, Object?> _sanitizeMap(Map<Object?, Object?> input) {
    final sanitized = <String, Object?>{};
    for (final entry in input.entries) {
      final key = entry.key.toString();
      if (cashierSensitiveKeys.contains(key.toLowerCase())) continue;
      sanitized[key] = _sanitizeValue(entry.value);
    }
    return sanitized;
  }

  static Object? _sanitizeValue(Object? value) {
    if (value is Map) {
      return Map<String, Object?>.unmodifiable(_sanitizeMap(value));
    }
    if (value is List) {
      return List<Object?>.unmodifiable(value.map(_sanitizeValue));
    }
    return value;
  }

  factory PurchaseSummary.fromJson(Map<String, dynamic> json) {
    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }
    final rawTotal = json['total_amount'] ?? json['total'];
    final rawCount = json['items_count'];
    return PurchaseSummary(
      id: _str(json['id']),
      reference: _firstStr(<Object?>[
        json['reference'],
        json['purchase_number'],
        json['number'],
      ]),
      supplierName: _firstStr(<Object?>[
        json['supplier_name'],
        json['supplier'],
      ]),
      status: _str(json['status']),
      totalAmount: rawTotal is num
          ? rawTotal.toDouble()
          : double.tryParse(rawTotal?.toString().trim() ?? ''),
      itemsCount: rawCount is num
          ? rawCount.toInt()
          : int.tryParse(rawCount?.toString().trim() ?? ''),
      createdAtRaw: _firstStr(<Object?>[
        json['created_at'],
        json['purchase_date'],
      ]),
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
