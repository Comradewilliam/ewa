/// Defensive read-only model for items returned by `GET /api/v1/stock/products`
/// using the unified `records / total / next_cursor` envelope.
class StockProductSummary {
  const StockProductSummary({
    this.id,
    this.name,
    this.sku,
    this.barcode,
    this.quantity,
    this.sellingPrice,
    this.category,
    this.updatedAt,
    this.updatedAtRaw,
    this.extra = const <String, Object?>{},
  });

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
    'name',
    'product_name',
    'title',
    'sku',
    'barcode',
    'quantity',
    'stock_quantity',
    'qty',
    'selling_price',
    'unit_price',
    'price',
    'category',
    'category_name',
    'updated_at',
    'created_at',
  };

  final String? id;
  final String? name;
  final String? sku;
  final String? barcode;
  final double? quantity;
  final double? sellingPrice;
  final String? category;
  final DateTime? updatedAt;
  final String? updatedAtRaw;
  final Map<String, Object?> extra;

  /// Returns a copy with all owner-only cost/buying/profit keys stripped
  /// recursively from [extra] (including nested Maps and Lists) for Cashier safety.
  StockProductSummary redactedForCashier() {
    if (extra.isEmpty) return this;
    final sanitizedExtra = _sanitizeMap(extra);
    return StockProductSummary(
      id: id,
      name: name,
      sku: sku,
      barcode: barcode,
      quantity: quantity,
      sellingPrice: sellingPrice,
      category: category,
      updatedAt: updatedAt,
      updatedAtRaw: updatedAtRaw,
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

  factory StockProductSummary.fromJson(Map<String, dynamic> json) {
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

    return StockProductSummary(
      id: _firstNonEmptyString(<Object?>[json['id']]),
      name: _firstNonEmptyString(<Object?>[
        json['name'],
        json['product_name'],
        json['title'],
      ]),
      sku: _firstNonEmptyString(<Object?>[json['sku']]),
      barcode: _firstNonEmptyString(<Object?>[json['barcode']]),
      quantity: _firstDouble(<Object?>[
        json['quantity'],
        json['stock_quantity'],
        json['qty'],
      ]),
      sellingPrice: _firstDouble(<Object?>[
        json['selling_price'],
        json['unit_price'],
        json['price'],
      ]),
      category: _firstNonEmptyString(<Object?>[
        json['category'],
        json['category_name'],
      ]),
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

/// Single item row inside `StockReceiptCreateRequest` (`POST /api/v1/stock/receipts`).
class StockReceiptRowDraft {
  const StockReceiptRowDraft({
    required this.productName,
    required this.quantity,
    this.unitPrice,
    this.sellingPrice,
    this.barcode,
  });

  final String productName;
  final int quantity;
  final double? unitPrice;
  final double? sellingPrice;
  final String? barcode;

  Map<String, Object?> toJson() {
    final cleanBarcode = barcode?.trim();
    return <String, Object?>{
      'product_name': productName.trim(),
      'quantity': quantity,
      if (unitPrice != null) 'unit_price': unitPrice,
      if (sellingPrice != null) 'selling_price': sellingPrice,
      if (cleanBarcode != null && cleanBarcode.isNotEmpty)
        'barcode': cleanBarcode,
    };
  }
}

/// Request payload matching OpenAPI `StockReceiptCreateRequest`.
///
/// Strictly omits `store_id` when `null` for single-location accounts.
class StockReceiptCreateRequest {
  const StockReceiptCreateRequest({
    required this.rows,
    this.storeId,
  });

  final int? storeId;
  final List<StockReceiptRowDraft> rows;

  Map<String, Object?> toJson() {
    return <String, Object?>{
      if (storeId != null) 'store_id': storeId,
      'rows': rows.map((row) => row.toJson()).toList(growable: false),
    };
  }
}

/// Defensive result returned by `POST /api/v1/stock/receipts`.
class StockReceiptResult {
  const StockReceiptResult({
    this.id,
    this.receiptNumber,
    this.itemsCount,
  });

  final String? id;
  final String? receiptNumber;
  final int? itemsCount;

  factory StockReceiptResult.fromJson(Map<String, dynamic> json) {
    final nested = json['receipt'] is Map
        ? Map<String, dynamic>.from(json['receipt'] as Map)
        : json;
    final rawCount = nested['items_count'] ?? nested['count'];
    return StockReceiptResult(
      id: nested['id']?.toString().trim(),
      receiptNumber:
          (nested['receipt_number'] ?? nested['number'] ?? nested['reference'])
              ?.toString()
              .trim(),
      itemsCount: rawCount is num
          ? rawCount.toInt()
          : int.tryParse(rawCount?.toString() ?? ''),
    );
  }
}
