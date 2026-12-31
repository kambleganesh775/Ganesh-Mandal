import '../config/app_constants.dart';

/// Strict input validators for all app forms.
class Validators {
  Validators._();

  static String? requiredText(String? value, {required String message, int maxLength = 80}) {
    final text = (value ?? '').trim();
    if (text.isEmpty || text.length > maxLength) return message;
    return null;
  }

  static String? positiveAmount(
    String? value, {
    required bool isEnglish,
    int? maxAllowed,
  }) {
    final text = (value ?? '').trim();
    final parsed = int.tryParse(text);
    if (parsed == null || parsed <= 0 || parsed > AppConstants.maxAmount) {
      return isEnglish ? 'Enter a valid whole rupee amount.' : 'योग्य रक्कम लिहा.';
    }
    if (maxAllowed != null && parsed > maxAllowed) {
      return isEnglish
          ? 'Amount cannot exceed pending balance (₹$maxAllowed).'
          : 'रक्कम बाकी वर्गणीपेक्षा (₹$maxAllowed) जास्त असू शकत नाही.';
    }
    return null;
  }

  static String? optionalPhone(String? value, {required bool isEnglish}) {
    final raw = (value ?? '').replaceAll(RegExp(r'[\s()-]'), '');
    if (raw.isEmpty) return null;
    if (RegExp(r'^[6-9]\d{9}$').hasMatch(raw) ||
        RegExp(r'^91[6-9]\d{9}$').hasMatch(raw) ||
        RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(raw)) {
      return null;
    }
    return isEnglish
        ? 'Enter a 10-digit mobile number or include country code.'
        : 'मोबाइल १० अंकांत किंवा देशकोडासह लिहा.';
  }

  static String normalizePhone(String? value) {
    final raw = (value ?? '').replaceAll(RegExp(r'[\s()-]'), '');
    if (raw.isEmpty) return '';
    if (RegExp(r'^[6-9]\d{9}$').hasMatch(raw)) return '91$raw';
    if (raw.startsWith('+')) return raw.substring(1);
    return raw;
  }

  static bool isValidUpiId(String value) {
    return RegExp(r'^[A-Za-z0-9._-]{2,100}@[A-Za-z0-9.-]{2,64}$')
        .hasMatch(value.trim());
  }

  static String? email(String? value, {required bool isEnglish}) {
    final text = (value ?? '').trim();
    if (text.isEmpty || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return isEnglish ? 'Enter a valid email address.' : 'योग्य ईमेल पत्ता लिहा.';
    }
    return null;
  }

  static String? password(String? value, {required bool isEnglish}) {
    if ((value ?? '').length < 6) {
      return isEnglish
          ? 'Password must be at least 6 characters.'
          : 'पासवर्ड किमान ६ अक्षरांचा असावा.';
    }
    return null;
  }
}
