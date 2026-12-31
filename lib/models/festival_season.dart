class FestivalSeason {
  const FestivalSeason({
    required this.id,
    required this.seasonYear,
    required this.openingBalance,
    required this.isActive,
    required this.receiptSeq,
    this.archivedAt,
  });

  final String id;
  final int seasonYear;
  final int openingBalance;
  final bool isActive;
  final int receiptSeq;
  final DateTime? archivedAt;

  factory FestivalSeason.fromJson(Map<String, dynamic> json) {
    return FestivalSeason(
      id: json['id'] as String,
      seasonYear: (json['season_year'] as num).toInt(),
      openingBalance: (json['opening_balance'] as num?)?.toInt() ?? 0,
      isActive: (json['is_active'] as bool?) ?? false,
      receiptSeq: (json['receipt_seq'] as num?)?.toInt() ?? 0,
      archivedAt: json['archived_at'] != null
          ? DateTime.tryParse(json['archived_at'] as String)
          : null,
    );
  }
}
