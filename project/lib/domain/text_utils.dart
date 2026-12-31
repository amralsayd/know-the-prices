import 'dart:math';

const _easternDigits = '٠١٢٣٤٥٦٧٨٩';
const _persianDigits = '۰۱۲۳۴۵۶۷۸۹';

String westernDigits(String s) => s.split('').map((c) {
      final i = _easternDigits.indexOf(c);
      if (i >= 0) return '$i';
      final j = _persianDigits.indexOf(c);
      return j >= 0 ? '$j' : c;
    }).join();

/// يقرأ السعر بالأرقام العربية أو الغربية، ويعيد null إذا لم يكن رقمًا موجبًا.
double? parsePrice(String input) {
  final s = westernDigits(input.trim()).replaceAll(RegExp('[٫,،]'), '.');
  if (!RegExp(r'^(\d+\.?\d*|\.\d+)$').hasMatch(s)) return null;
  final v = double.parse(s);
  return v > 0 && v.isFinite ? v : null;
}

/// توحيد أشكال الحروف حتى يجد البحث «البان» عند كتابة «ألبان».
String normalizeArabic(String s) => westernDigits(s.trim().toLowerCase())
    .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

String formatAmount(double v) {
  final s = v.toStringAsFixed(3);
  return s.endsWith('0') ? v.toStringAsFixed(2) : s;
}

String formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

Iterable<String> _searchWords(String query) => normalizeArabic(query)
    .split(RegExp(r'\s+'))
    .map((w) => w.length > 4 && w.startsWith('ال') ? w.substring(2) : w)
    .where((w) => w.isNotEmpty);

/// كل كلمات البحث موجودة، بأي ترتيب ومع «ال» أو دونها.
bool matchesSearch(String text, String query) {
  final target = normalizeArabic(text);
  return _searchWords(query).every(target.contains);
}

/// نسبة كلمات البحث الموجودة في النص، من 0 إلى 1، مع السماح بفروق النطق والقراءة.
double searchScore(String text, String query) {
  final target = _searchWords(text).toList();
  final words = _searchWords(query).where((w) => w.length > 1).toList();
  bool found(String w) => target.any((t) =>
      t.contains(w) || editDistance(t, w) <= (w.length >= 6 ? 2 : (w.length >= 4 ? 1 : 0)));
  return words.isEmpty ? 0 : words.where(found).length / words.length;
}

/// عدد الحروف المختلفة بين كلمتين.
int editDistance(String a, String b) {
  var row = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      next.add([row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)].reduce(min));
    }
    row = next;
  }
  return row.last;
}
