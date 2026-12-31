import '../core/utils/formatters.dart';

class ContributionPayment {
  const ContributionPayment({
    required this.id,
    required this.seasonId,
    required this.contributorId,
    required this.payerNameMr,
    required this.payerNameEn,
    required this.amount,
    required this.paymentMode,
    required this.paymentDate,
    this.createdAt,
  });

  final String id;
  final String seasonId;
  final String contributorId;
  final String payerNameMr;
  final String payerNameEn;
  final int amount;
  final String paymentMode;
  final DateTime paymentDate;
  final DateTime? createdAt;

  String displayName({required bool isEnglish}) =>
      isEnglish ? payerNameEn : payerNameMr;

  factory ContributionPayment.fromJson(Map<String, dynamic> json) {
    return ContributionPayment(
      id: json['id'] as String,
      seasonId: json['season_id'] as String,
      contributorId: json['contributor_id'] as String,
      payerNameMr: (json['payer_name_mr'] as String?) ?? '',
      payerNameEn: (json['payer_name_en'] as String?) ?? '',
      amount: (json['amount'] as num).toInt(),
      paymentMode: (json['payment_mode'] as String?) ?? 'cash',
      paymentDate: Formatters.parseIsoDate(json['payment_date'] as String?) ?? DateTime.now(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}
