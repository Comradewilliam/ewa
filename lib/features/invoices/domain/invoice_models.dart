/// Defensive read-only model for items returned by `GET /api/v1/invoices`
/// (invoices, receipts, and proformas) using the unified `records / next_cursor`
/// envelope.
class InvoiceSummary {
  const InvoiceSummary({
    this.id,
    this.documentNumber,
    this.documentType,
    this.customerName,
    this.phone,
    this.totalAmount,
    this.paidAmount,
    this.balanceAmount,
    this.status,
    this.createdAt,
    this.createdAtRaw,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> _knownKeys = <String>{
    'id',
    'document_number',
    'invoice_number',
    'number',
    'document_type',
    'type',
    'customer_name',
    'phone',
    'customer_phone',
    'total_amount',
    'total',
    'amount',
    'paid_amount',
    'amount_paid',
    'balance_amount',
    'balance',
    'status',
    'payment_status',
    'created_at',
    'issued_at',
  };

  final String? id;
  final String? documentNumber;
  final String? documentType;
  final String? customerName;
  final String? phone;
  final double? totalAmount;
  final double? paidAmount;
  final double? balanceAmount;
  final String? status;
  final DateTime? createdAt;
  final String? createdAtRaw;
  final Map<String, Object?> extra;

  factory InvoiceSummary.fromJson(Map<String, dynamic> json) {
    final rawCreated = _firstNonEmptyString(<Object?>[
      json['created_at'],
      json['issued_at'],
    ]);
    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }

    return InvoiceSummary(
      id: _firstNonEmptyString(<Object?>[json['id']]),
      documentNumber: _firstNonEmptyString(<Object?>[
        json['document_number'],
        json['invoice_number'],
        json['number'],
      ]),
      documentType: _firstNonEmptyString(<Object?>[
        json['document_type'],
        json['type'],
      ]),
      customerName: _firstNonEmptyString(<Object?>[json['customer_name']]),
      phone: _firstNonEmptyString(<Object?>[
        json['phone'],
        json['customer_phone'],
      ]),
      totalAmount: _firstDouble(<Object?>[
        json['total_amount'],
        json['total'],
        json['amount'],
      ]),
      paidAmount: _firstDouble(<Object?>[
        json['paid_amount'],
        json['amount_paid'],
      ]),
      balanceAmount: _firstDouble(<Object?>[
        json['balance_amount'],
        json['balance'],
      ]),
      status: _firstNonEmptyString(<Object?>[
        json['status'],
        json['payment_status'],
      ]),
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

/// Single line item inside `CreateInvoiceRequest` matching OpenAPI
/// `InvoiceCreateRequest.rows[]`.
class InvoiceRowDraft {
  const InvoiceRowDraft({
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.description,
  });

  final String productName;
  final int quantity;
  final double unitPrice;
  final String? description;

  Map<String, Object?> toJson() {
    final cleanDesc = description?.trim();
    return <String, Object?>{
      'product_name': productName.trim(),
      'quantity': quantity < 1 ? 1 : quantity,
      'unit_price': unitPrice,
      if (cleanDesc != null && cleanDesc.isNotEmpty) 'description': cleanDesc,
    };
  }
}

/// Request payload matching OpenAPI `InvoiceCreateRequest` (`POST /api/v1/invoices`).
///
/// Strictly omits `store_id` when `null`.
class CreateInvoiceRequest {
  const CreateInvoiceRequest({
    required this.customerName,
    required this.rows,
    this.storeId,
    this.documentType = 'invoice',
    this.phone,
    this.notificationMode = 'sms',
  });

  final int? storeId;
  final String documentType;
  final String customerName;
  final String? phone;
  final String notificationMode;
  final List<InvoiceRowDraft> rows;

  Map<String, Object?> toJson() {
    final cleanPhone = phone?.trim();
    return <String, Object?>{
      if (storeId != null) 'store_id': storeId,
      'document_type': documentType.trim().isEmpty
          ? 'invoice'
          : documentType.trim().toLowerCase(),
      'customer_name': customerName.trim(),
      if (cleanPhone != null && cleanPhone.isNotEmpty) 'phone': cleanPhone,
      'notification_mode': notificationMode.trim().isEmpty
          ? 'sms'
          : notificationMode.trim().toLowerCase(),
      'rows': rows.map((row) => row.toJson()).toList(growable: false),
    };
  }
}

/// Defensive result returned by `POST /api/v1/invoices`.
class CreatedInvoiceResult {
  const CreatedInvoiceResult({
    this.id,
    this.documentNumber,
    this.documentType,
  });

  final String? id;
  final String? documentNumber;
  final String? documentType;

  factory CreatedInvoiceResult.fromJson(Map<String, dynamic> json) {
    final nested = json['invoice'] is Map
        ? Map<String, dynamic>.from(json['invoice'] as Map)
        : json;
    return CreatedInvoiceResult(
      id: nested['id']?.toString().trim(),
      documentNumber: (nested['document_number'] ??
              nested['invoice_number'] ??
              nested['number'])
          ?.toString()
          .trim(),
      documentType:
          (nested['document_type'] ?? nested['type'])?.toString().trim(),
    );
  }
}
