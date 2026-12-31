/// Converts whole-rupee amounts (0..99,99,999) into English or Marathi words for receipts.
class AmountWords {
  AmountWords._();

  static const List<String> _enOnes = [
    '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight', 'Nine',
    'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen', 'Sixteen',
    'Seventeen', 'Eighteen', 'Nineteen',
  ];

  static const List<String> _enTens = [
    '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy', 'Eighty', 'Ninety',
  ];

  static const List<String> _mrNumbers = [
    'शून्य', 'एक', 'दोन', 'तीन', 'चार', 'पाच', 'सहा', 'सात', 'आठ', 'नऊ',
    'दहा', 'अकरा', 'बारा', 'तेरा', 'चौदा', 'पंधरा', 'सोळा', 'सतरा', 'अठरा', 'एकोणीस',
    'वीस', 'एकवीस', 'बावीस', 'तेवीस', 'चोवीस', 'पंचवीस', 'सव्वीस', 'सत्तावीस', 'अठ्ठावीस', 'एकोणतीस',
    'तीस', 'एकतीस', 'बत्तीस', 'तेहतीस', 'चौतीस', 'पस्तीस', 'छत्तीस', 'सदतीस', 'अडतीस', 'एकोणचाळीस',
    'चाळीस', 'एक्केचाळीस', 'बेचाळीस', 'त्रेचाळीस', 'चव्वेचाळीस', 'पंचेचाळीस', 'सेहेचाळीस', 'सत्तेचाळीस', 'अठ्ठेचाळीस', 'एकोणपन्नास',
    'पन्नास', 'एक्कावन्न', 'बावन्न', 'त्रेपन्न', 'चोपन्न', 'पंचावन्न', 'छप्पन्न', 'सत्तावन्न', 'अठ्ठावन्न', 'एकोणसाठ',
    'साठ', 'एकसष्ठ', 'बासष्ठ', 'त्रेसष्ठ', 'चौसष्ठ', 'पासष्ठ', 'सहासष्ठ', 'सदुसष्ठ', 'अडुसष्ठ', 'एकोणसत्तर',
    'सत्तर', 'एक्काहत्तर', 'बाहत्तर', 'त्र्याहत्तर', 'चौऱ्याहत्तर', 'पंच्याहत्तर', 'शहात्तर', 'सत्त्याहत्तर', 'अठ्ठ्याहत्तर', 'एकोणऐंशी',
    'ऐंशी', 'एक्क्याऐंशी', 'ब्याऐंशी', 'त्र्याऐंशी', 'चौऱ्याऐंशी', 'पंच्याऐंशी', 'शहाऐंशी', 'सत्त्याऐंशी', 'अठ्ठ्याऐंशी', 'एकोणनव्वद',
    'नव्वद', 'एक्क्याण्णव', 'ब्याण्णव', 'त्र्याण्णव', 'चौऱ्याण्णव', 'पंच्याण्णव', 'शहाण्णव', 'सत्त्याण्णव', 'अठ्ठ्याण्णव', 'नव्व्याण्णव',
  ];

  static String format(int amount, {required bool isEnglish}) {
    if (amount <= 0) {
      return isEnglish ? 'Zero Only' : 'शून्य फक्त';
    }
    if (isEnglish) {
      return '${_toEnglish(amount)} Only';
    }
    return '${_toMarathi(amount)} फक्त';
  }

  static String _twoDigitsEn(int n) {
    if (n < 20) return _enOnes[n];
    final tens = _enTens[n ~/ 10];
    final ones = _enOnes[n % 10];
    return ones.isEmpty ? tens : '$tens $ones';
  }

  static String _toEnglish(int n) {
    final parts = <String>[];
    final crore = n ~/ 10000000;
    n %= 10000000;
    final lakh = n ~/ 100000;
    n %= 100000;
    final thousand = n ~/ 1000;
    n %= 1000;
    final hundred = n ~/ 100;
    n %= 100;

    if (crore > 0) parts.add('${_toEnglish(crore)} Crore');
    if (lakh > 0) parts.add('${_twoDigitsEn(lakh)} Lakh');
    if (thousand > 0) parts.add('${_twoDigitsEn(thousand)} Thousand');
    if (hundred > 0) parts.add('${_enOnes[hundred]} Hundred');
    if (n > 0) parts.add(_twoDigitsEn(n));
    return parts.join(' ');
  }

  static String _toMarathi(int n) {
    final parts = <String>[];
    final crore = n ~/ 10000000;
    n %= 10000000;
    final lakh = n ~/ 100000;
    n %= 100000;
    final thousand = n ~/ 1000;
    n %= 1000;
    final hundred = n ~/ 100;
    n %= 100;

    if (crore > 0) parts.add('${_mrNumbers[crore.clamp(0, 99)]} कोटी');
    if (lakh > 0) parts.add('${_mrNumbers[lakh]} लाख');
    if (thousand > 0) parts.add('${_mrNumbers[thousand]} हजार');
    if (hundred > 0) {
      if (hundred == 1 && n == 0) {
        parts.add('शंभर');
      } else {
        parts.add(hundred == 1 ? 'एकशे' : '${_mrNumbers[hundred]}शे');
      }
    }
    if (n > 0) parts.add(_mrNumbers[n]);
    return parts.join(' ');
  }
}
