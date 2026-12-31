class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.seasonId,
    required this.category,
    required this.plannedAmount,
  });

  final String id;
  final String seasonId;
  final String category;
  final int plannedAmount;

  factory BudgetItem.fromJson(Map<String, dynamic> json) {
    return BudgetItem(
      id: json['id'] as String,
      seasonId: json['season_id'] as String,
      category: json['category'] as String,
      plannedAmount: (json['planned_amount'] as num?)?.toInt() ?? 0,
    );
  }
}

class MandalSettings {
  const MandalSettings({
    required this.upiId,
    required this.payeeName,
    this.mandalNameMr = 'गोपाळ कृष्ण नगर रहिवासी मंडळ',
    this.mandalNameEn = 'Gopal Krishna Nagar Rahivasi Mandal',
  });

  final String upiId;
  final String payeeName;
  final String mandalNameMr;
  final String mandalNameEn;

  factory MandalSettings.fromJson(Map<String, dynamic> json) {
    return MandalSettings(
      upiId: (json['upi_id'] as String?) ?? '',
      payeeName: (json['payee_name'] as String?) ?? 'Gopal Krishna Nagar Rahivasi Mandal',
      mandalNameMr: (json['mandal_name_mr'] as String?) ?? 'गोपाळ कृष्ण नगर रहिवासी मंडळ',
      mandalNameEn: (json['mandal_name_en'] as String?) ?? 'Gopal Krishna Nagar Rahivasi Mandal',
    );
  }
}

class EntryHistoryItem {
  const EntryHistoryItem({
    required this.id,
    required this.seasonId,
    required this.kind,
    required this.entryId,
    required this.receiptNumber,
    required this.beforeSnapshot,
    required this.afterSnapshot,
    required this.changedAt,
  });

  final String id;
  final String seasonId;
  final String kind;
  final String entryId;
  final String receiptNumber;
  final Map<String, dynamic> beforeSnapshot;
  final Map<String, dynamic> afterSnapshot;
  final DateTime changedAt;

  factory EntryHistoryItem.fromJson(Map<String, dynamic> json) {
    return EntryHistoryItem(
      id: json['id'] as String,
      seasonId: json['season_id'] as String,
      kind: (json['kind'] as String?) ?? '',
      entryId: (json['entry_id'] as String?) ?? '',
      receiptNumber: (json['receipt_number'] as String?) ?? '',
      beforeSnapshot: Map<String, dynamic>.from((json['before_snapshot'] as Map?) ?? {}),
      afterSnapshot: Map<String, dynamic>.from((json['after_snapshot'] as Map?) ?? {}),
      changedAt: DateTime.tryParse((json['changed_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
