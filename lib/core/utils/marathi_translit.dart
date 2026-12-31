/// Offline English-to-Marathi spelling suggestion helper (ported from source HTML).
class MarathiTranslit {
  MarathiTranslit._();

  static const Map<String, String> _wordMap = {
    'omkar': 'ओंकार', 'sanjay': 'संजय', 'vinod': 'विनोद', 'abhay': 'अभय',
    'mohan': 'मोहन', 'mayur': 'मयूर', 'yogesh': 'योगेश', 'manoj': 'मनोज',
    'nilesh': 'नीलेश', 'harshal': 'हर्षल', 'sanket': 'संकेत', 'swapnil': 'स्वप्नील',
    'aarti': 'आरती', 'arati': 'आरती', 'mahaprasad': 'महाप्रसाद',
    'visarjan': 'विसर्जन', 'utsav': 'उत्सव', 'ganeshotsav': 'गणेशोत्सव',
    'ganapati': 'गणपती', 'ganpati': 'गणपती', 'ganesh': 'गणेश', 'bappa': 'बाप्पा',
    'shree': 'श्री', 'shri': 'श्री', 'krishna': 'कृष्ण', 'gopal': 'गोपाळ',
    'nagar': 'नगर', 'mandal': 'मंडळ', 'rahivasi': 'रहिवासी', 'vargani': 'वर्गणी',
    'mandap': 'मंडप', 'decoration': 'डेकोरेशन', 'light': 'लाईट', 'lighting': 'लाइटिंग',
    'sound': 'साऊंड', 'system': 'सिस्टीम', 'flowers': 'फ्लॉवर्स', 'prasad': 'प्रसाद',
    'rent': 'रेंट', 'bill': 'बिल', 'shop': 'शॉप', 'store': 'स्टोअर',
    'society': 'सोसायटी', 'traders': 'ट्रेडर्स', 'kirana': 'किराणा',
    'hotel': 'हॉटेल', 'medical': 'मेडिकल', 'general': 'जनरल',
    'mumbai': 'मुंबई', 'pune': 'पुणे', 'thane': 'ठाणे', 'maharashtra': 'महाराष्ट्र',
  };

  static const List<MapEntry<String, List<String>>> _vowels = [
    MapEntry('aa', ['आ', 'ा']), MapEntry('ee', ['ई', 'ी']),
    MapEntry('ii', ['ई', 'ी']), MapEntry('oo', ['ऊ', 'ू']),
    MapEntry('uu', ['ऊ', 'ू']), MapEntry('ai', ['ऐ', 'ै']),
    MapEntry('au', ['औ', 'ौ']), MapEntry('a', ['अ', '']),
    MapEntry('i', ['इ', 'ि']), MapEntry('u', ['उ', 'ु']),
    MapEntry('e', ['ए', 'े']), MapEntry('o', ['ओ', 'ो']),
  ];

  static const List<MapEntry<String, String>> _letters = [
    MapEntry('chh', 'छ'), MapEntry('ksh', 'क्ष'), MapEntry('dny', 'ज्ञ'),
    MapEntry('gny', 'ज्ञ'), MapEntry('shr', 'श्र'), MapEntry('kh', 'ख'),
    MapEntry('gh', 'घ'), MapEntry('ch', 'च'), MapEntry('jh', 'झ'),
    MapEntry('th', 'थ'), MapEntry('dh', 'ध'), MapEntry('ph', 'फ'),
    MapEntry('bh', 'भ'), MapEntry('sh', 'श'), MapEntry('zh', 'झ'),
    MapEntry('ny', 'न्य'), MapEntry('tr', 'त्र'), MapEntry('dr', 'द्र'),
    MapEntry('pr', 'प्र'), MapEntry('br', 'ब्र'), MapEntry('kr', 'क्र'),
    MapEntry('gr', 'ग्र'), MapEntry('st', 'स्ट'), MapEntry('sk', 'स्क'),
    MapEntry('b', 'ब'), MapEntry('c', 'क'), MapEntry('d', 'द'),
    MapEntry('f', 'फ'), MapEntry('g', 'ग'), MapEntry('h', 'ह'),
    MapEntry('j', 'ज'), MapEntry('k', 'क'), MapEntry('l', 'ल'),
    MapEntry('m', 'म'), MapEntry('n', 'न'), MapEntry('p', 'प'),
    MapEntry('q', 'क'), MapEntry('r', 'र'), MapEntry('s', 'स'),
    MapEntry('t', 'त'), MapEntry('v', 'व'), MapEntry('w', 'व'),
    MapEntry('x', 'क्स'), MapEntry('y', 'य'), MapEntry('z', 'झ'),
  ];

  static String suggest(String input) {
    return input.replaceAllMapped(RegExp(r'[A-Za-z]+'), (match) {
      var word = match.group(0)!.toLowerCase();
      if (_wordMap.containsKey(word)) return _wordMap[word]!;

      final out = StringBuffer();
      var prevConsonant = false;
      while (word.isNotEmpty) {
        MapEntry<String, List<String>>? matchedVowel;
        for (final v in _vowels) {
          if (word.startsWith(v.key)) {
            matchedVowel = v;
            break;
          }
        }
        if (matchedVowel != null) {
          if (prevConsonant) {
            final matra = matchedVowel.value[1];
            out.write(matra.isNotEmpty
                ? matra
                : (word.length == 1 ? 'ा' : ''));
          } else {
            out.write(matchedVowel.value[0]);
          }
          word = word.substring(matchedVowel.key.length);
          prevConsonant = false;
          continue;
        }

        if (RegExp(r'^[nm][kgcjtdpb]').hasMatch(word) && out.isNotEmpty) {
          out.write('ं');
          word = word.substring(1);
          prevConsonant = false;
          continue;
        }

        MapEntry<String, String>? matchedLetter;
        for (final l in _letters) {
          if (word.startsWith(l.key)) {
            matchedLetter = l;
            break;
          }
        }
        if (matchedLetter != null) {
          final text = out.toString();
          if (prevConsonant && text.endsWith(matchedLetter.value)) {
            out.write('्');
          }
          out.write(matchedLetter.value);
          word = word.substring(matchedLetter.key.length);
          prevConsonant = true;
        } else {
          out.write(word[0]);
          word = word.substring(1);
          prevConsonant = false;
        }
      }
      return out.toString();
    });
  }
}
