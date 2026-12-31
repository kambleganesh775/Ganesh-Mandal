/// Core brand and domain constants for Gopal Krishna Nagar Rahivasi Mandal.
class AppConstants {
  AppConstants._();

  static const String mandalNameMr = 'गोपाळ कृष्ण नगर रहिवासी मंडळ';
  static const String mandalNameEn = 'Gopal Krishna Nagar Rahivasi Mandal';
  static const int mandalEstYear = 1989;
  static const String mandalRegMr = 'महा/४३१/९५';
  static const String mandalRegEn = 'Maha/431/95';
  static const String logoAssetPath = 'assets/images/mandal_logo.webp';
  static const String receiptTemplateAssetPath = 'assets/images/receipt_template.jpg';
  static const String billsBucketName = 'expense-bills';
  static const int maxBillBytes = 2 * 1024 * 1024; // 2 MB
  static const int maxAmount = 99999999;

  /// TEMPORARY testing flag: shows "Clear all entries" in Settings.
  /// Set to `false` when testing is finished to hide the option completely.
  static const bool enableTestingResetData = true;

  /// Contributor categories: (key, Marathi label, English label)
  static const List<CategoryOption> contributorCategories = [
    CategoryOption('resident', 'रहिवासी', 'Resident'),
    CategoryOption('shopkeeper', 'दुकानदार', 'Shopkeeper'),
    CategoryOption('society', 'सोसायटी', 'Housing society'),
    CategoryOption('organization', 'संस्था / कंपनी', 'Organization / Company'),
    CategoryOption('individual', 'वैयक्तिक देणगीदार', 'Individual donor'),
    CategoryOption('other', 'इतर', 'Other'),
    CategoryOption('unclassified', 'वर्गीकरण बाकी', 'Unclassified'),
  ];

  /// Expense categories: (key, Marathi label, English label)
  static const List<CategoryOption> expenseCategories = [
    CategoryOption('mandap', 'मंडप', 'Mandap'),
    CategoryOption('decor', 'सजावट', 'Decoration'),
    CategoryOption('prasad', 'प्रसाद', 'Prasad'),
    CategoryOption('electric', 'वीज', 'Electricity'),
    CategoryOption('transport', 'वाहतूक', 'Transport'),
    CategoryOption('program', 'कार्यक्रम', 'Event'),
    CategoryOption('other', 'इतर', 'Other'),
  ];

  /// Payment modes for contributions (strictly cash, upi, bank)
  static const List<CategoryOption> contributionModes = [
    CategoryOption('cash', 'रोख', 'Cash'),
    CategoryOption('upi', 'UPI', 'UPI'),
    CategoryOption('bank', 'बँक', 'Bank'),
  ];

  /// Payment modes for expenses (includes unknown)
  static const List<CategoryOption> expenseModes = [
    CategoryOption('cash', 'रोख', 'Cash'),
    CategoryOption('upi', 'UPI', 'UPI'),
    CategoryOption('bank', 'बँक', 'Bank'),
    CategoryOption('unknown', 'नोंद नाही', 'Not recorded'),
  ];

  static String contributorCategoryLabel(
    String key, {
    required bool isEnglish,
    String customLabel = '',
  }) {
    if (key == 'other' && customLabel.trim().isNotEmpty) {
      return customLabel.trim();
    }
    final match = contributorCategories.firstWhere(
      (c) => c.key == key,
      orElse: () => contributorCategories.last,
    );
    return isEnglish ? match.labelEn : match.labelMr;
  }

  static String expenseCategoryLabel(String key, {required bool isEnglish}) {
    final match = expenseCategories.firstWhere(
      (c) => c.key == key,
      orElse: () => expenseCategories.last,
    );
    return isEnglish ? match.labelEn : match.labelMr;
  }

  static String paymentModeLabel(String key, {required bool isEnglish}) {
    final match = expenseModes.firstWhere(
      (c) => c.key == key,
      orElse: () => expenseModes.last,
    );
    return isEnglish ? match.labelEn : match.labelMr;
  }
}

class CategoryOption {
  const CategoryOption(this.key, this.labelMr, this.labelEn);

  final String key;
  final String labelMr;
  final String labelEn;

  String label({required bool isEnglish}) => isEnglish ? labelEn : labelMr;
}
