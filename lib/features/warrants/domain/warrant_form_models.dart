/// Pure Dart safe HTML-to-plain-text sanitizer for `terms_html` previews.
///
/// Strips `<script>`/`<style>` blocks and all HTML tags, converts block/list
/// tags into readable line breaks, and decodes common HTML entities without
/// ever rendering raw HTML or embedding a WebView.
String sanitizeHtmlToPlainText(String? html) {
  if (html == null || html.trim().isEmpty) return '';
  var text = html;

  // Remove script and style blocks completely.
  text = text.replaceAll(
    RegExp(r'<(script|style)\b[^>]*>[\s\S]*?<\/\1>', caseSensitive: false),
    ' ',
  );

  // Convert common block/line-break elements into readable newlines/bullets.
  text = text.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  text = text.replaceAll(
    RegExp(r'<li\b[^>]*>', caseSensitive: false),
    '\n• ',
  );
  text = text.replaceAll(
    RegExp(r'</(p|div|li|h[1-6]|tr|ul|ol|blockquote)>', caseSensitive: false),
    '\n',
  );

  // Strip all remaining HTML tags.
  text = text.replaceAll(RegExp(r'<[^>]*>'), '');

  // Decode common HTML entities.
  text = text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'");

  // Normalize horizontal spaces per line and collapse excess blank lines.
  final lines = text
      .split('\n')
      .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
      .toList(growable: false);

  final normalized = <String>[];
  var previousBlank = false;
  for (final line in lines) {
    if (line.isEmpty) {
      if (!previousBlank && normalized.isNotEmpty) {
        normalized.add('');
      }
      previousBlank = true;
    } else {
      normalized.add(line);
      previousBlank = false;
    }
  }

  return normalized.join('\n').trim();
}

/// A selectable warranty duration option returned by `GET /warrants/form-options`.
class WarrantyPeriodOption {
  const WarrantyPeriodOption({
    required this.label,
    required this.days,
  });

  final String label;
  final int days;

  factory WarrantyPeriodOption.fromJson(Map<String, dynamic> json) {
    final days = _parseInt(json['days'] ?? json['warranty_days'] ?? json['value']);
    final rawLabel = (json['label'] ?? json['name'] ?? '').toString().trim();
    final label = rawLabel.isNotEmpty ? rawLabel : '$days days';
    return WarrantyPeriodOption(label: label, days: days);
  }

  static int _parseInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '') ?? 0;
  }
}

/// Authoritative warrant creation defaults returned by `GET /api/v1/warrants/form-options`.
class WarrantFormOptions {
  const WarrantFormOptions({
    required this.warrantyPeriods,
    required this.defaultWarrantyDays,
    this.termsHtml,
    this.recordAsSaleDefault = false,
    this.notificationMode = 'sms',
    this.invoiceNotificationMode,
    this.whatsappEnabled = false,
    this.smsCredits = 0,
    this.warrantCredits = 0,
  });

  final List<WarrantyPeriodOption> warrantyPeriods;
  final int defaultWarrantyDays;
  final String? termsHtml;
  final bool recordAsSaleDefault;
  final String notificationMode;
  final String? invoiceNotificationMode;
  final bool whatsappEnabled;
  final double smsCredits;
  final double warrantCredits;

  bool get isOutOfWarrantCredits => warrantCredits <= 0;

  /// Safe plain-text preview derived from [termsHtml].
  String get plainTermsText => sanitizeHtmlToPlainText(termsHtml);

  factory WarrantFormOptions.fromJson(Map<String, dynamic> json) {
    final parsedPeriods = <WarrantyPeriodOption>[];
    final rawPeriods = json['warranty_periods'];
    if (rawPeriods is List) {
      for (final item in rawPeriods) {
        if (item is Map) {
          final option =
              WarrantyPeriodOption.fromJson(Map<String, dynamic>.from(item));
          if (option.days > 0) {
            parsedPeriods.add(option);
          }
        } else if (item is num && item.toInt() > 0) {
          final days = item.toInt();
          parsedPeriods.add(WarrantyPeriodOption(label: '$days days', days: days));
        }
      }
    }

    final rawDefaultDays = _parseInt(json['default_warranty_days']);
    final defaultDays = rawDefaultDays > 0
        ? rawDefaultDays
        : (parsedPeriods.isNotEmpty ? parsedPeriods.first.days : 365);

    if (parsedPeriods.isEmpty) {
      parsedPeriods.addAll(<WarrantyPeriodOption>[
        WarrantyPeriodOption(label: '$defaultDays days', days: defaultDays),
      ]);
    }

    final rawTerms = json['terms_html']?.toString();
    final rawNotification = (json['notification_mode'] ?? 'sms').toString().trim();
    final rawInvoiceMode = json['invoice_notification_mode']?.toString().trim();

    return WarrantFormOptions(
      warrantyPeriods: List<WarrantyPeriodOption>.unmodifiable(parsedPeriods),
      defaultWarrantyDays: defaultDays,
      termsHtml: rawTerms != null && rawTerms.trim().isNotEmpty ? rawTerms : null,
      recordAsSaleDefault: _parseBool(json['record_as_sale_default']),
      notificationMode: rawNotification.isNotEmpty ? rawNotification : 'sms',
      invoiceNotificationMode:
          rawInvoiceMode != null && rawInvoiceMode.isNotEmpty
              ? rawInvoiceMode
              : null,
      whatsappEnabled: _parseBool(json['whatsapp_enabled']),
      smsCredits: _parseDouble(json['sms_credits']),
      warrantCredits: _parseDouble(
        json['warrant_credits'] ?? json['document_credits'],
      ),
    );
  }

  static int _parseInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '') ?? 0;
  }

  static double _parseDouble(Object? raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString().trim() ?? '') ?? 0.0;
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

/// Customer autosuggest item from `GET /api/v1/customer-suggestions`.
class CustomerSuggestion {
  const CustomerSuggestion({
    this.id,
    required this.name,
    this.phone,
    this.email,
  });

  final String? id;
  final String name;
  final String? phone;
  final String? email;

  factory CustomerSuggestion.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ??
            json['customer_name'] ??
            json['full_name'] ??
            '')
        .toString()
        .trim();
    final phone = (json['phone'] ?? json['customer_phone'] ?? '').toString().trim();
    final email = (json['email'] ?? '').toString().trim();
    final id = json['id']?.toString().trim();
    return CustomerSuggestion(
      id: id != null && id.isNotEmpty ? id : null,
      name: name.isNotEmpty ? name : 'Unnamed Customer',
      phone: phone.isNotEmpty ? phone : null,
      email: email.isNotEmpty ? email : null,
    );
  }
}

/// Product autosuggest item from `GET /api/v1/product-suggestions`.
///
/// Never exposes `buying_price` or `purchase_price`.
class ProductSuggestion {
  const ProductSuggestion({
    this.id,
    required this.name,
    this.unitPrice,
    this.stockProductId,
  });

  final String? id;
  final String name;
  final double? unitPrice;
  final int? stockProductId;

  factory ProductSuggestion.fromJson(Map<String, dynamic> json) {
    final name =
        (json['name'] ?? json['product_name'] ?? json['title'] ?? '')
            .toString()
            .trim();
    final rawId = json['id'];
    final stockId = _parseNullableInt(json['stock_product_id'] ?? rawId);
    final price = _parseNullableDouble(
      json['unit_price'] ?? json['selling_price'] ?? json['price'],
    );
    return ProductSuggestion(
      id: rawId?.toString().trim(),
      name: name.isNotEmpty ? name : 'Unnamed Product',
      unitPrice: price,
      stockProductId: stockId,
    );
  }

  static int? _parseNullableInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '');
  }

  static double? _parseNullableDouble(Object? raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString().trim() ?? '');
  }
}

/// Single item row inside `CreateWarrantRequest.rows`.
class WarrantItemDraft {
  const WarrantItemDraft({
    required this.productName,
    this.serialNumber,
    this.quantity = 1,
    this.unitPrice,
    this.stockProductId,
  });

  final String productName;
  final String? serialNumber;
  final int quantity;
  final double? unitPrice;
  final int? stockProductId;

  Map<String, Object?> toJson() {
    final cleanSerial = serialNumber?.trim();
    return <String, Object?>{
      'product_name': productName.trim(),
      if (cleanSerial != null && cleanSerial.isNotEmpty)
        'serial_number': cleanSerial,
      if (quantity > 1) 'quantity': quantity,
      if (unitPrice != null) 'unit_price': unitPrice,
      if (stockProductId != null && stockProductId! > 0)
        'stock_product_id': stockProductId,
    };
  }
}

/// Request payload for `POST /api/v1/warrants` matching OpenAPI `WarrantCreateRequest`.
///
/// Strictly omits `store_id` when `null` so single-location accounts never
/// trigger `422 invalid_store`.
class CreateWarrantRequest {
  const CreateWarrantRequest({
    required this.customerName,
    required this.phone,
    required this.warrantyDays,
    required this.rows,
    this.storeId,
    this.recordAsSale = false,
    this.notificationMode = 'sms',
    this.termsHtml,
    this.note,
    this.existingCustomer = false,
  });

  final String customerName;
  final String phone;
  final int warrantyDays;
  final List<WarrantItemDraft> rows;
  final int? storeId;
  final bool recordAsSale;
  final String notificationMode;
  final String? termsHtml;
  final String? note;
  final bool existingCustomer;

  Map<String, Object?> toJson() {
    final cleanMode = notificationMode.trim().toLowerCase();
    final cleanNote = note?.trim();
    return <String, Object?>{
      if (storeId != null) 'store_id': storeId,
      'customer_name': customerName.trim(),
      'phone': phone.trim(),
      'warranty_days': warrantyDays,
      'record_as_sale': recordAsSale,
      if (existingCustomer) 'existing_customer': true,
      if (cleanMode.isNotEmpty && cleanMode != 'none')
        'notification_mode': cleanMode,
      if (termsHtml != null && termsHtml!.trim().isNotEmpty)
        'terms_html': termsHtml,
      if (cleanNote != null && cleanNote.isNotEmpty) 'note': cleanNote,
      'rows': rows.map((row) => row.toJson()).toList(growable: false),
    };
  }
}

/// Defensive result parsed from `POST /api/v1/warrants`.
class CreatedWarrantResult {
  const CreatedWarrantResult({
    this.id,
    this.uuid,
    this.number,
    this.customerName,
    this.status,
  });

  final String? id;
  final String? uuid;
  final String? number;
  final String? customerName;
  final String? status;

  factory CreatedWarrantResult.fromJson(Map<String, dynamic> json) {
    final nested = json['warrant'] is Map
        ? Map<String, dynamic>.from(json['warrant'] as Map)
        : json;
    return CreatedWarrantResult(
      id: nested['id']?.toString().trim(),
      uuid: (nested['uuid'] ?? nested['warrant_uuid'])?.toString().trim(),
      number: (nested['number'] ?? nested['hash_code'] ?? nested['short_code'])
          ?.toString()
          .trim(),
      customerName: nested['customer_name']?.toString().trim(),
      status: nested['status']?.toString().trim(),
    );
  }
}
