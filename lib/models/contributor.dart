class Contributor {
  const Contributor({
    required this.id,
    required this.seasonId,
    required this.nameMr,
    required this.nameEn,
    required this.phone,
    required this.category,
    required this.categoryCustom,
    required this.expectedAmount,
    required this.paidAmount,
    required this.isCommitteeMember,
  });

  final String id;
  final String seasonId;
  final String nameMr;
  final String nameEn;
  final String phone;
  final String category;
  final String categoryCustom;
  final int expectedAmount;
  final int paidAmount;
  final bool isCommitteeMember;

  int get pendingAmount => (expectedAmount - paidAmount).clamp(0, expectedAmount);
  bool get isFullyPaid => paidAmount >= expectedAmount;

  String displayName({required bool isEnglish}) =>
      isEnglish ? (nameEn.isNotEmpty ? nameEn : nameMr) : (nameMr.isNotEmpty ? nameMr : nameEn);

  factory Contributor.fromJson(Map<String, dynamic> json) {
    return Contributor(
      id: json['id'] as String,
      seasonId: json['season_id'] as String,
      nameMr: (json['name_mr'] as String?) ?? '',
      nameEn: (json['name_en'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'unclassified',
      categoryCustom: (json['category_custom'] as String?) ?? '',
      expectedAmount: (json['expected_amount'] as num).toInt(),
      paidAmount: (json['paid_amount'] as num?)?.toInt() ?? 0,
      isCommitteeMember: (json['is_committee_member'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'season_id': seasonId,
        'name_mr': nameMr.trim(),
        'name_en': nameEn.trim(),
        'phone': phone.trim(),
        'category': category,
        'category_custom': categoryCustom.trim(),
        'expected_amount': expectedAmount,
        'is_committee_member': isCommitteeMember,
      };
}
