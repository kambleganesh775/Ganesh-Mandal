import '../core/utils/formatters.dart';

class ReceiptRecord {
  const ReceiptRecord({
    required this.id,
    required this.seasonId,
    required this.paymentId,
    required this.receiptNumber,
    required this.seasonYear,
    required this.payerNameMr,
    required this.payerNameEn,
    required this.amount,
    required this.paymentMode,
    required this.paymentDate,
    required this.revision,
  });

  final String id;
  final String seasonId;
  final String paymentId;
  final String receiptNumber;
  final int seasonYear;
  final String payerNameMr;
  final String payerNameEn;
  final int amount;
  final String paymentMode;
  final DateTime paymentDate;
  final int revision;

  String displayPayer({required bool isEnglish}) =>
      isEnglish ? payerNameEn : payerNameMr;

  factory ReceiptRecord.fromJson(Map<String, dynamic> json) {
    return ReceiptRecord(
      id: json['id'] as String,
      seasonId: json['season_id'] as String,
      paymentId: json['payment_id'] as String,
      receiptNumber: (json['receipt_number'] as String?) ?? '',
      seasonYear: (json['season_year'] as num).toInt(),
      payerNameMr: (json['payer_name_mr'] as String?) ?? '',
      payerNameEn: (json['payer_name_en'] as String?) ?? '',
      amount: (json['amount'] as num).toInt(),
      paymentMode: (json['payment_mode'] as String?) ?? 'cash',
      paymentDate: Formatters.parseIsoDate(json['payment_date'] as String?) ?? DateTime.now(),
      revision: (json['revision'] as num?)?.toInt() ?? 0,
    );
  }
}
