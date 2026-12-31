/// Lightweight bilingual helper supporting Marathi (`mr`) and English (`en`).
class L10n {
  const L10n(this.languageCode);

  final String languageCode;

  bool get isEnglish => languageCode == 'en';

  /// Returns Marathi or English string according to the active language.
  String t(String mr, String en) => isEnglish ? en : mr;

  String get appName =>
      t('गोपाळ कृष्ण नगर रहिवासी मंडळ', 'Gopal Krishna Nagar Rahivasi Mandal');

  // Navigation
  String get navHome => t('आढावा', 'Home');
  String get navCollect => t('वर्गणी', 'Collect');
  String get navExpenses => t('खर्च', 'Expenses');
  String get navReceipts => t('पावत्या', 'Receipts');
  String get navTools => t('साधने', 'Tools');
  String get navMembers => t('सदस्य', 'Members');
  String get navReports => t('रिपोर्ट', 'Reports');
  String get navSettings => t('सेटिंग्ज', 'Settings');

  // Common actions
  String get save => t('जतन करा', 'Save');
  String get cancel => t('रद्द', 'Cancel');
  String get edit => t('बदला', 'Edit');
  String get delete => t('काढा', 'Delete');
  String get close => t('बंद करा', 'Close');
  String get retry => t('पुन्हा प्रयत्न करा', 'Retry');
  String get search => t('शोधा', 'Search');
  String get all => t('सर्व', 'All');
  String get pending => t('बाकी', 'Pending');
  String get complete => t('पूर्ण', 'Complete');
  String get noData => t('कोणतीही माहिती उपलब्ध नाही.', 'No data available.');
  String get loading => t('माहिती लोड होत आहे…', 'Loading data…');
  String get logout => t('लॉगआउट', 'Log out');
  String get addNew => t('+ नवीन नोंद', '+ New entry');
  String get confirmDelete => t('तुम्हाला ही नोंद काढायची आहे का?', 'Are you sure you want to delete this record?');
}
