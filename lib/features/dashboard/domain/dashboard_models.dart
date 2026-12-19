/// Store-scoped dashboard summary matching OpenAPI `Dashboard` schema
/// (`GET /api/v1/dashboard`).
class DashboardData {
  const DashboardData({
    required this.warrantCount,
    required this.totalSales,
    required this.stockValue,
    required this.smsCredits,
    required this.documentCredits,
    required this.whatsappCredits,
    this.trialActive = false,
    this.stockSubscriptionActive = false,
    this.stockDashboardAccess = false,
    this.stockAccessModel,
  });

  final int warrantCount;
  final double totalSales;
  final double stockValue;
  final double smsCredits;
  final double documentCredits;
  final double whatsappCredits;
  final bool trialActive;
  final bool stockSubscriptionActive;
  final bool stockDashboardAccess;
  final String? stockAccessModel;

  /// True when the business has zero or negative document/warrant credits.
  bool get isOutOfDocumentCredits => documentCredits <= 0;

  /// True when the Stock Dashboard module is not unlocked for this business.
  bool get isStockLocked => !stockDashboardAccess;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      warrantCount: _requireInt(json, 'warrant_count'),
      totalSales: _parseOptionalDouble(json, 'total_sales'),
      stockValue: _parseOptionalDouble(json, 'stock_value'),
      smsCredits: _requireDouble(json, 'sms_credits'),
      documentCredits: _requireDouble(json, 'document_credits'),
      whatsappCredits: _requireDouble(json, 'whatsapp_credits'),
      trialActive: _parseBool(json['trial_active']),
      stockSubscriptionActive: _parseBool(json['stock_subscription_active']),
      stockDashboardAccess: _parseBool(json['stock_dashboard_access']),
      stockAccessModel: _parseNullableString(json['stock_access_model']),
    );
  }

  static int _requireInt(Map<String, dynamic> json, String key) {
    if (!json.containsKey(key) || json[key] == null) {
      throw FormatException('Missing required Dashboard field: $key');
    }
    final raw = json[key];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) {
      final parsed = int.tryParse(raw.trim()) ?? double.tryParse(raw.trim())?.toInt();
      if (parsed != null) return parsed;
    }
    throw FormatException('Invalid integer value for Dashboard.$key');
  }

  static double _parseOptionalDouble(Map<String, dynamic> json, String key) {
    if (!json.containsKey(key) || json[key] == null) {
      return 0.0;
    }
    return _requireDouble(json, key);
  }

  static double _requireDouble(Map<String, dynamic> json, String key) {
    if (!json.containsKey(key) || json[key] == null) {
      throw FormatException('Missing required Dashboard field: $key');
    }
    final raw = json[key];
    if (raw is num) return raw.toDouble();
    if (raw is String) {
      final parsed = double.tryParse(raw.trim());
      if (parsed != null) return parsed;
    }
    throw FormatException('Invalid numeric value for Dashboard.$key');
  }

  static bool _parseBool(Object? raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final normalized = raw.trim().toLowerCase();
      return normalized == 'true' || normalized == '1' || normalized == 'yes';
    }
    return false;
  }

  static String? _parseNullableString(Object? raw) {
    if (raw == null) return null;
    final trimmed = raw.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
