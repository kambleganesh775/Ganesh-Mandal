/// Converts raw network/server exceptions into friendly bilingual user messages.
class ErrorFormatter {
  ErrorFormatter._();

  static bool isNetworkError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('no address associated with hostname') ||
        msg.contains('network is unreachable') ||
        msg.contains('connection timed out') ||
        msg.contains('connection refused') ||
        msg.contains('connection closed') ||
        msg.contains('clientexception');
  }

  static String friendly(Object error, {required bool isEnglish}) {
    if (isNetworkError(error)) {
      return isEnglish
          ? 'No internet connection. Please turn on mobile data or Wi-Fi and try again.'
          : 'इंटरनेट कनेक्शन नाही. कृपया मोबाइल डेटा किंवा Wi-Fi चालू करून पुन्हा प्रयत्न करा.';
    }
    final raw = error.toString();
    if (raw.contains('AuthException')) {
      return raw.replaceFirst(RegExp(r'^.*?message:\s*'), '').replaceAll(RegExp(r',.*$'), '').trim();
    }
    return isEnglish
        ? 'Something went wrong. Please try again.'
        : 'काहीतरी चूक झाली. कृपया पुन्हा प्रयत्न करा.';
  }
}
