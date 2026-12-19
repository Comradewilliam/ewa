/// Store-scoped warrant report summary returned by `GET /api/v1/reports/warrants`.
///
/// Verified live `SCH-01` payload returns stringified integer counts
/// (e.g. `{"total": "1", "active": "1", "revoked": "0"}`); this parser safely
/// coerces both numeric strings and JSON numbers.
class WarrantReportSummary {
  const WarrantReportSummary({
    required this.total,
    required this.active,
    required this.revoked,
    this.expired = 0,
  });

  final int total;
  final int active;
  final int revoked;
  final int expired;

  double get activeRatio => total <= 0 ? 0.0 : (active / total).clamp(0.0, 1.0);

  factory WarrantReportSummary.fromJson(Map<String, dynamic> json) {
    return WarrantReportSummary(
      total: _parseInt(json['total']),
      active: _parseInt(json['active']),
      revoked: _parseInt(json['revoked']),
      expired: _parseInt(json['expired']),
    );
  }

  static int _parseInt(Object? raw) {
    if (raw == null) return 0;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) {
      final trimmed = raw.trim();
      return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt() ?? 0;
    }
    return 0;
  }
}
