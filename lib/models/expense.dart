import '../core/utils/formatters.dart';

class Expense {
  const Expense({
    required this.id,
    required this.seasonId,
    required this.nameMr,
    required this.nameEn,
    required this.amount,
    required this.category,
    required this.paymentMode,
    this.expenseDate,
    this.billStoragePath,
    this.createdAt,
  });

  final String id;
  final String seasonId;
  final String nameMr;
  final String nameEn;
  final int amount;
  final String category;
  final String paymentMode;
  final DateTime? expenseDate;
  final String? billStoragePath;
  final DateTime? createdAt;

  bool get hasBill => billStoragePath != null && billStoragePath!.isNotEmpty;

  String displayName({required bool isEnglish}) =>
      isEnglish ? (nameEn.isNotEmpty ? nameEn : nameMr) : (nameMr.isNotEmpty ? nameMr : nameEn);

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as String,
      seasonId: json['season_id'] as String,
      nameMr: (json['name_mr'] as String?) ?? '',
      nameEn: (json['name_en'] as String?) ?? '',
      amount: (json['amount'] as num).toInt(),
      category: (json['category'] as String?) ?? 'other',
      paymentMode: (json['payment_mode'] as String?) ?? 'unknown',
      expenseDate: Formatters.parseIsoDate(json['expense_date'] as String?),
      billStoragePath: json['bill_storage_path'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'season_id': seasonId,
        'name_mr': nameMr.trim(),
        'name_en': nameEn.trim(),
        'amount': amount,
        'category': category,
        'payment_mode': paymentMode,
        'expense_date': expenseDate != null ? Formatters.isoDate(expenseDate!) : null,
        'bill_storage_path': billStoragePath,
      };
}
