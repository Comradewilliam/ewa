/// Server-authoritative credit balances matching OpenAPI `CreditBalances`
/// (`GET /api/v1/credits/balances`).
class CreditBalancesData {
  const CreditBalancesData({
    required this.sms,
    required this.warrant,
    required this.whatsapp,
  });

  final double sms;
  final double warrant;
  final double whatsapp;

  bool get isOutOfWarrantCredits => warrant <= 0;

  factory CreditBalancesData.fromJson(Map<String, dynamic> json) {
    return CreditBalancesData(
      sms: _requireDouble(json, 'sms'),
      warrant: _requireDouble(json, 'warrant'),
      whatsapp: _requireDouble(json, 'whatsapp'),
    );
  }

  static double _requireDouble(Map<String, dynamic> json, String key) {
    if (!json.containsKey(key) || json[key] == null) {
      throw FormatException('Missing required CreditBalances field: $key');
    }
    final raw = json[key];
    if (raw is num) return raw.toDouble();
    if (raw is String) {
      final parsed = double.tryParse(raw.trim());
      if (parsed != null) return parsed;
    }
    throw FormatException('Invalid numeric value for CreditBalances.$key');
  }
}
