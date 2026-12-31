const _small = [
  'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', //
  'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen',
  'nineteen',
];
const _tens = ['twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety'];
const _names = {
  'sar': 'riyals', 'sr': 'riyals', 'qar': 'riyals', 'egp': 'pounds', 'aed': 'dirhams', //
  'kwd': 'dinars', 'bhd': 'dinars', 'jod': 'dinars', 'omr': 'rials', 'usd': 'dollars', 'eur': 'euros',
  r'$': 'dollars', '€': 'euros', '£': 'pounds', 'reals': 'riyals', 'reais': 'riyals',
  'royals': 'riyals', 'rials': 'rials', 'riyal': 'riyals', 'real': 'riyals',
};
const _money =
    r'(?:riyals?|rials?|pounds?|dirhams?|dinars?|dollars?|euros?|liras?|shekels?|ouguiya|halalas?|piast(?:re|er)s?|cents?|fils|pence)';

/// يحول الأسعار الإنجليزية المنطوقة إلى أرقام يفهمها محلل الجمل.
/// الأعداد في اسم المنتج مثل Seven Up تبقى كما هي، لأن التحويل قبل العملة أو بعد for فقط.
String englishNumbers(String text) {
  if (!RegExp('[A-Za-z]').hasMatch(text)) return text;
  final number = [..._small, ..._tens, 'hundred', 'thousand'].join('|');
  final phrase = '(?:$number)(?:(?:[ -]+and)?[ -]+(?:$number))*';
  var out = text
      // «SAR 6.5» و«\$6.5» إلى «6.5 riyals».
      .replaceAllMapped(
          RegExp(r'(\b(?:sar|sr|qar|egp|aed|kwd|bhd|jod|omr|usd|eur)\b|[$€£])\s*(\d+(?:[.,]\d+)?)',
              caseSensitive: false),
          (m) => '${m[2]} ${_names[m[1]!.toLowerCase()]}')
      .replaceAllMapped(
          RegExp(r'(\d)\s*(sar|sr|qar|egp|aed|kwd|bhd|jod|omr|usd|eur|reals?|reais|royals)\b',
              caseSensitive: false),
          (m) => '${m[1]} ${_names[m[2]!.toLowerCase()]}');
  out = out.replaceAllMapped(
      RegExp('\\b($phrase)(?=(?:[ -]+and[ -]+an?[ -]+(?:half|quarter))?\\s+$_money\\b)',
          caseSensitive: false),
      (m) => '${_value(m[1]!)}');
  out = out.replaceAllMapped(
      RegExp('\\b(for|price)\\s+($phrase)(?=\\s*(?:\$|[.?!]|and\\b|from\\b|at\\b))', caseSensitive: false),
      (m) => '${m[1]} ${_value(m[2]!)}');
  // «6 and a half riyals» و«6 riyals and a half».
  out = out.replaceAllMapped(
      RegExp('(\\d+)((?:\\s+$_money)?)\\s+and\\s+(?:a\\s+)?(half|quarter)\\b', caseSensitive: false),
      (m) => '${m[1]}.${m[3]!.toLowerCase() == 'half' ? '5' : '25'}${m[2]}');
  // «6 riyals and 50 halalas».
  return out.replaceAllMapped(
      RegExp('($_money)\\s+and\\s+(\\d+)', caseSensitive: false), (m) => '${m[1]} و ${m[2]}');
}

int _value(String phrase) {
  var total = 0, part = 0;
  for (final w in phrase.toLowerCase().split(RegExp(r'[ -]+'))) {
    if (_small.contains(w)) {
      part += _small.indexOf(w);
    } else if (_tens.contains(w)) {
      part += (_tens.indexOf(w) + 2) * 10;
    } else if (w == 'hundred') {
      part = (part == 0 ? 1 : part) * 100;
    } else if (w == 'thousand') {
      total += (part == 0 ? 1 : part) * 1000;
      part = 0;
    }
  }
  return total + part;
}
