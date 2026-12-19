/// Defensive read-only model for items returned by `GET /api/v1/sales`
/// using the unified `records / total / next_cursor` envelope.
class SaleSummary {
  const SaleSummary({
    this.id,
    this.reference,
    this.customerName,
    this.phone,
    this.paymentMode,
    this.totalAmount,
    this.status,
    this.createdAt,
    this.createdAtRaw,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> cashierSensitiveKeys = <String>{
    'buying_price',
    'purchase_price',
    'cost_price',
    'buying_cost',
    'total_cost',
    'profit',
    'net_profit',
    'gross_profit',
    'margin',
  };

  static const Set<String> _knownKeys = <String>{
    'id',
    'reference',
    'sale_number',
    'number',
    'customer_name',
    'phone',
    'customer_phone',
    'payment_mode',
    'payment_method',
    'total_amount',
    'total',
    'amount',
    'status',
    'created_at',
    'sale_date',
  };

  final String? id;
  final String? reference;
  final String? customerName;
  final String? phone;
  final String? paymentMode;
  final double? totalAmount;
  final String? status;
  final DateTime? createdAt;
  final String? createdAtRaw;
  final Map<String, Object?> extra;

  /// Recursively strips cost/buying/profit/margin keys from [extra] so
  /// Cashiers never receive profit or cost figures.
  SaleSummary redactedForCashier() {
    if (extra.isEmpty) return this;
    final sanitizedExtra = _sanitizeMap(extra);
    return SaleSummary(
      id: id,
      reference: reference,
      customerName: customerName,
      phone: phone,
      paymentMode: paymentMode,
      totalAmount: totalAmount,
      status: status,
      createdAt: createdAt,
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

  factory SaleSummary.fromJson(Map<String, dynamic> json) {
    final rawCreated = _firstNonEmptyString(<Object?>[
      json['created_at'],
      json['sale_date'],
    ]);
    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }

    return SaleSummary(
      id: _firstNonEmptyString(<Object?>[json['id']]),
      reference: _firstNonEmptyString(<Object?>[
        json['reference'],
        json['sale_number'],
        json['number'],
      ]),
      customerName: _firstNonEmptyString(<Object?>[json['customer_name']]),
      phone: _firstNonEmptyString(<Object?>[
        json['phone'],
        json['customer_phone'],
      ]),
      paymentMode: _firstNonEmptyString(<Object?>[
        json['payment_mode'],
        json['payment_method'],
      ]),
      totalAmount: _firstDouble(<Object?>[
        json['total_amount'],
        json['total'],
        json['amount'],
      ]),
      status: _firstNonEmptyString(<Object?>[json['status']]),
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

/// Single item row inside `CreateSaleRequest` matching OpenAPI `SaleItemInput`.
class SaleItemDraft {
  const SaleItemDraft({
    this.stockProductId,
    this.productName,
    this.barcode,
    this.quantity = 1,
    this.serial,
  });

  final int? stockProductId;
  final String? productName;
  final String? barcode;
  final int quantity;
  final String? serial;

  Map<String, Object?> toJson() {
    final cleanName = productName?.trim();
    final cleanBarcode = barcode?.trim();
    final cleanSerial = serial?.trim();
    return <String, Object?>{
      if (stockProductId != null && stockProductId! > 0)
        'stock_product_id': stockProductId,
      if (cleanName != null && cleanName.isNotEmpty) 'product_name': cleanName,
      if (cleanBarcode != null && cleanBarcode.isNotEmpty)
        'barcode': cleanBarcode,
      'quantity': quantity < 1 ? 1 : quantity,
      if (cleanSerial != null && cleanSerial.isNotEmpty) 'serial': cleanSerial,
    };
  }
}

/// Request payload matching OpenAPI `SaleCreateRequest` (`POST /api/v1/sales`).
///
/// Strictly omits `store_id` when `null`.
class CreateSaleRequest {
  const CreateSaleRequest({
    required this.rows,
    this.storeId,
    this.customerName,
    this.phone,
    this.paymentMode = 'cash',
    this.createWarrant = false,
    this.warrantyDays,
  });

  final int? storeId;
  final String? customerName;
  final String? phone;
  final String paymentMode;
  final bool createWarrant;
  final int? warrantyDays;
  final List<SaleItemDraft> rows;

  Map<String, Object?> toJson() {
    final cleanCustomer = customerName?.trim();
    final cleanPhone = phone?.trim();
    return <String, Object?>{
      if (storeId != null) 'store_id': storeId,
      if (cleanCustomer != null && cleanCustomer.isNotEmpty)
        'customer_name': cleanCustomer,
      if (cleanPhone != null && cleanPhone.isNotEmpty) 'phone': cleanPhone,
      'payment_mode': paymentMode.trim().isEmpty ? 'cash' : paymentMode.trim(),
      'create_warrant': createWarrant,
      if (createWarrant && warrantyDays != null) 'warranty_days': warrantyDays,
      'rows': rows.map((row) => row.toJson()).toList(growable: false),
    };
  }
}

/// Defensive result returned by `POST /api/v1/sales`.
class CreatedSaleResult {
  const CreatedSaleResult({
    this.id,
    this.reference,
    this.totalAmount,
  });

  final String? id;
  final String? reference;
  final double? totalAmount;

  factory CreatedSaleResult.fromJson(Map<String, dynamic> json) {
    final nested = json['sale'] is Map
        ? Map<String, dynamic>.from(json['sale'] as Map)
        : json;
    final rawTotal = nested['total_amount'] ?? nested['total'];
    return CreatedSaleResult(
      id: nested['id']?.toString().trim(),
      reference: (nested['reference'] ?? nested['sale_number'] ?? nested['number'])
          ?.toString()
          .trim(),
      totalAmount: rawTotal is num
          ? rawTotal.toDouble()
          : double.tryParse(rawTotal?.toString() ?? ''),
    );
  }
}
