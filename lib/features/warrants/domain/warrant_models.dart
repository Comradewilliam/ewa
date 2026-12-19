/// Defensive read-only model for items returned by `GET /api/v1/warrants`
/// (`ListData.items`, currently untyped in OpenAPI v1.0.0 / `SCH-01`).
///
/// Safely extracts common documented/observed fields without crashing on
/// missing optional keys, while retaining unknown fields in [extra].
class WarrantSummary {
  const WarrantSummary({
    this.id,
    this.uuid,
    this.warrantHashCode,
    this.customerName,
    this.phone,
    this.productName,
    this.serialNumber,
    this.price,
    this.status,
    this.issuedAt,
    this.issuedAtRaw,
    this.expiresAt,
    this.expiresAtRaw,
    this.extra = const <String, Object?>{},
  });

  /// Financial/cost keys that must never be exposed to Cashier views.
  static const Set<String> cashierSensitiveKeys = <String>{
    'buying_price',
    'purchase_price',
    'cost_price',
    'buying_cost',
    'profit',
    'margin',
    'net_profit',
  };

  static const Set<String> _knownKeys = <String>{
    'id',
    'uuid',
    'warrant_uuid',
    'number',
    'hash_code',
    'short_code',
    'code',
    'customer_name',
    'phone',
    'customer_phone',
    'product_name',
    'item_name',
    'serial_number',
    'imei',
    'serial',
    'price',
    'unit_price',
    'selling_price',
    'total_price',
    'status',
    'warranty_status',
    'issued_at',
    'created_at',
    'date_issued',
    'expires_at',
    'expiry_date',
    'valid_until',
  };

  final String? id;
  final String? uuid;
  final String? warrantHashCode;
  final String? customerName;
  final String? phone;
  final String? productName;
  final String? serialNumber;
  final double? price;
  final String? status;
  final DateTime? issuedAt;
  final String? issuedAtRaw;
  final DateTime? expiresAt;
  final String? expiresAtRaw;
  final Map<String, Object?> extra;

  /// Human-readable short identifier for cards (`hash_code`, `uuid` prefix, or `id`).
  String get displayReference {
    if (warrantHashCode != null && warrantHashCode!.isNotEmpty) {
      return warrantHashCode!;
    }
    if (uuid != null && uuid!.isNotEmpty) {
      return uuid!.length > 8 ? uuid!.substring(0, 8) : uuid!;
    }
    if (id != null && id!.isNotEmpty) {
      return '#$id';
    }
    return 'Unassigned';
  }

  /// Returns a copy with all owner-only cost/buying-price/profit keys stripped
  /// recursively from [extra] (including nested Maps and Lists) for strict
  /// Cashier view safety.
  WarrantSummary redactedForCashier() {
    if (extra.isEmpty) return this;
    final sanitizedExtra = _sanitizeMap(extra);
    return WarrantSummary(
      id: id,
      uuid: uuid,
      warrantHashCode: warrantHashCode,
      customerName: customerName,
      phone: phone,
      productName: productName,
      serialNumber: serialNumber,
      price: price,
      status: status,
      issuedAt: issuedAt,
      issuedAtRaw: issuedAtRaw,
      expiresAt: expiresAt,
      expiresAtRaw: expiresAtRaw,
      extra: Map<String, Object?>.unmodifiable(sanitizedExtra),
    );
  }

  static Map<String, Object?> _sanitizeMap(Map<Object?, Object?> input) {
    final sanitized = <String, Object?>{};
    for (final entry in input.entries) {
      final key = entry.key.toString();
      if (cashierSensitiveKeys.contains(key.toLowerCase())) {
        continue;
      }
      sanitized[key] = _sanitizeValue(entry.value);
    }
    return sanitized;
  }

  static Object? _sanitizeValue(Object? value) {
    if (value is Map) {
      return Map<String, Object?>.unmodifiable(_sanitizeMap(value));
    }
    if (value is List) {
      return List<Object?>.unmodifiable(
        value.map(_sanitizeValue),
      );
    }
    return value;
  }

  factory WarrantSummary.fromJson(Map<String, dynamic> json) {
    final customerMap = json['customer'] is Map
        ? Map<String, dynamic>.from(json['customer'] as Map)
        : null;
    final productMap = json['product'] is Map
        ? Map<String, dynamic>.from(json['product'] as Map)
        : null;

    final rawIssued = _firstNonEmptyString(<Object?>[
      json['issued_at'],
      json['created_at'],
      json['date_issued'],
    ]);
    final rawExpires = _firstNonEmptyString(<Object?>[
      json['expires_at'],
      json['expiry_date'],
      json['valid_until'],
    ]);

    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }

    return WarrantSummary(
      id: _firstNonEmptyString(<Object?>[json['id']]),
      uuid: _firstNonEmptyString(<Object?>[
        json['uuid'],
        json['warrant_uuid'],
      ]),
      warrantHashCode: _firstNonEmptyString(<Object?>[
        json['number'],
        json['hash_code'],
        json['short_code'],
        json['code'],
      ]),
      customerName: _firstNonEmptyString(<Object?>[
        json['customer_name'],
        customerMap?['name'],
        customerMap?['full_name'],
      ]),
      phone: _firstNonEmptyString(<Object?>[
        json['phone'],
        json['customer_phone'],
        customerMap?['phone'],
      ]),
      productName: _firstNonEmptyString(<Object?>[
        json['product_name'],
        json['item_name'],
        productMap?['name'],
      ]),
      serialNumber: _firstNonEmptyString(<Object?>[
        json['serial_number'],
        json['imei'],
        json['serial'],
      ]),
      price: _firstDouble(<Object?>[
        json['price'],
        json['unit_price'],
        json['selling_price'],
        json['total_price'],
      ]),
      status: _firstNonEmptyString(<Object?>[
        json['status'],
        json['warranty_status'],
      ]),
      issuedAt: rawIssued != null ? DateTime.tryParse(rawIssued) : null,
      issuedAtRaw: rawIssued,
      expiresAt: rawExpires != null ? DateTime.tryParse(rawExpires) : null,
      expiresAtRaw: rawExpires,
      extra: Map<String, Object?>.unmodifiable(extraFields),
    );
  }

  static String? _firstNonEmptyString(List<Object?> candidates) {
    for (final candidate in candidates) {
      if (candidate == null) continue;
      if (candidate is Map || candidate is List) continue;
      final trimmed = candidate.toString().trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  static double? _firstDouble(List<Object?> candidates) {
    for (final candidate in candidates) {
      if (candidate == null) continue;
      if (candidate is num) return candidate.toDouble();
      if (candidate is String) {
        final parsed = double.tryParse(candidate.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }
}
