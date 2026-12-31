import 'package:intl/intl.dart';

/// Formatting helpers for INR currency, dates, Devanagari digits, and UPI links.
class Formatters {
  Formatters._();

  static final NumberFormat _inr = NumberFormat('#,##,##0', 'en_IN');

  static String rupees(num amount) {
    final absVal = amount.abs().round();
    final prefix = amount < 0 ? '−₹' : '₹';
    return '$prefix${_inr.format(absVal)}';
  }

  static String toDevanagariDigits(String input) {
    const dev = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    final buffer = StringBuffer();
    for (final ch in input.split('')) {
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        buffer.write(dev[code - 48]);
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString();
  }

  static String seasonYearLabel(int year, {required bool isEnglish}) {
    return isEnglish ? '$year' : toDevanagariDigits('$year');
  }

  static String shortDate(DateTime? date) {
    if (date == null) return '';
    return DateFormat('dd/MM/yyyy').format(date);
  }

  static String isoDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static DateTime? parseIsoDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }

  static String initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.characters.first.toUpperCase();
  }

  static String buildUpiUri({
    required String upiId,
    required String payeeName,
    String? amount,
  }) {
    final query = <String, String>{
      'pa': upiId.trim(),
      'pn': payeeName.trim(),
      'cu': 'INR',
      if (amount != null && amount.trim().isNotEmpty) 'am': amount.trim(),
    };
    return Uri(scheme: 'upi', host: 'pay', queryParameters: query).toString();
  }

  static String buildWhatsAppReminderUrl({
    required String phone,
    required String donorName,
    required String mandalName,
    required num pendingAmount,
    required bool isEnglish,
  }) {
    final cleaned = phone.replaceAll(RegExp(r'[\s()+-]'), '');
    if (cleaned.isEmpty) return '';
    final normalized =
        RegExp(r'^[6-9]\d{9}$').hasMatch(cleaned) ? '91$cleaned' : cleaned;
    final msg = isEnglish
        ? 'Hello $donorName,\nYour contribution of ${rupees(pendingAmount)} to $mandalName is pending. Please pay when convenient. Thank you.'
        : 'नमस्कार $donorName,\n$mandalName यांच्याकडे आपली ${rupees(pendingAmount)} वर्गणी बाकी आहे. कृपया सोयीने जमा करावी. धन्यवाद.';
    return 'https://wa.me/$normalized?text=${Uri.encodeComponent(msg)}';
  }
}

extension _StringChars on String {
  Iterable<String> get characters => runes.map((r) => String.fromCharCode(r));
}
