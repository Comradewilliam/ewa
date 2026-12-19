/// Defensive read-only model for `GET /api/v1/finance/entries`
/// (expenses and other-income ledger entries).
class FinanceEntrySummary {
  const FinanceEntrySummary({
    this.id,
    this.entryType,
    this.category,
    this.description,
    this.amount,
    this.entryDateRaw,
    this.extra = const <String, Object?>{},
  });

  static const Set<String> _knownKeys = <String>{
    'id',
    'entry_type',
    'type',
    'category',
    'description',
    'title',
    'note',
    'amount',
    'entry_date',
    'date',
    'created_at',
  };

  final String? id;
  final String? entryType;
  final String? category;
  final String? description;
  final double? amount;
  final String? entryDateRaw;
  final Map<String, Object?> extra;

  factory FinanceEntrySummary.fromJson(Map<String, dynamic> json) {
    final extraFields = <String, Object?>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extraFields[entry.key] = entry.value;
      }
    }
    final rawAmount = json['amount'];
    return FinanceEntrySummary(
      id: _str(json['id']),
      entryType: _firstStr(<Object?>[json['entry_type'], json['type']]),
      category: _str(json['category']),
      description: _firstStr(<Object?>[
        json['description'],
        json['title'],
        json['note'],
      ]),
      amount: rawAmount is num
          ? rawAmount.toDouble()
          : double.tryParse(rawAmount?.toString().trim() ?? ''),
      entryDateRaw: _firstStr(<Object?>[
        json['entry_date'],
        json['date'],
        json['created_at'],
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
