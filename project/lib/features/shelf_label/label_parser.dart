import 'dart:typed_data';

import '../../domain/language.dart';
import '../../domain/text_utils.dart';
import 'ocr_engine.dart';

class LabelInfo {
  const LabelInfo({this.name, this.price, this.store});
  final String? name;
  final double? price;
  final String? store;
}

LabelInfo parseLabel(List<OcrLine> lines, List<String> savedStores) => LabelInfo(
    name: findName(lines),
    price: findPrice(lines)?.value,
    store: findStore(lines, savedStores));

/// قراءة سريعة، ثم قراءة ثانية أدق فقط إذا كان السعر غير مؤكد أو بلا كسور.
Future<LabelInfo> readLabel(
    OcrEngine engine, Uint8List image, List<String> savedStores) async {
  final first = await engine.read(image);
  final price = findPrice(first);
  if (price != null && price.hasDecimals) return parseLabel(first, savedStores);
  final second = await engine.read(image, shortSide: 736);
  final again = findPrice(second);
  // الكسور تكمل الرقم نفسه، ولا نستبدل سعرًا بسعر مختلف.
  final better = price == null ||
      (again != null && again.hasDecimals && again.value.truncate() == price.value.truncate());
  return LabelInfo(
    name: findName(first) ?? findName(second),
    price: (better ? again : price)?.value,
    store: findStore([...first, ...second], savedStores),
  );
}

class LabelPrice {
  const LabelPrice(this.value, {required this.hasDecimals});
  final double value;
  final bool hasDecimals;
}

final _currency = RegExp(r'(SAR|SR|EGP|LE|ريال|ر\.?س|جنيه|ج\.?م|[#$⃁])', caseSensitive: false);
final _written = RegExp(r'SAR|SR|ريال', caseSensitive: false);
final _whole = RegExp(r'^[^\d]?\s*(\d{1,5})(?:[.,](\d{1,3}))?[^\d]?$');
final _fraction = RegExp(r'^[.,]?(\d{2})[.,]?$');

/// السعر هو الرقم الأكبر حجمًا على البطاقة، والسعر القديم المشطوب يُكتب أصغر.
LabelPrice? findPrice(List<OcrLine> all) {
  final lines = all.where((l) => l.isRead).toList();
  LabelPrice? best;
  var bestHeight = 0.0;
  var bestWeight = 0.0;
  var sure = false;
  for (final line in lines) {
    final text = westernDigits(line.text).replaceAll(_currency, '').trim();
    if (text.contains('%') || RegExp(r'^[.,]').hasMatch(text)) continue;
    final match = _whole.firstMatch(text);
    if (match == null) continue;
    var whole = match[1]!;
    var written = match[2];
    if (written == null && line.smallTail && whole.length > 2) {
      written = whole.substring(whole.length - 2);
      whole = whole.substring(0, whole.length - 2);
    }
    // سعر كامل بكسوره وعملته في سطر واحد أوضح من رقم منفرد أكبر منه قليلًا.
    var weight = line.height;
    if (written != null) weight *= 1.5;
    if (_written.hasMatch(line.text)) weight *= 1.5;
    if (weight <= bestWeight) continue;
    final decimals = written ?? _fractionBeside(line, lines);
    final value = double.parse('$whole.${decimals ?? '0'}');
    if (value <= 0) continue;
    best = LabelPrice(value, hasDecimals: decimals != null);
    bestHeight = line.height;
    bestWeight = weight;
    // رمز الريال الجديد غير معروف للنموذج، فيقرؤه كرمز آخر وتقل ثقته مع أن الرقم صحيح.
    final symbol = RegExp(r'^[^\dA-Za-z.,]\s*\d{2}').hasMatch(westernDigits(line.text));
    sure = line.score >= (symbol ? 0.5 : 0.55);
  }
  // رقم أكبر بكثير لم يُقرأ جيدًا يعني أن المختار غالبًا هو السعر القديم.
  if (all.any((l) =>
      l.height > bestHeight * 1.8 &&
      // الكلام المكتوب بالطول على جانب البطاقة ليس سعرًا.
      l.width > l.height * 0.8 &&
      l.width < l.height * 4 &&
      (!l.isRead || l.text.contains(RegExp(r'\d'))))) {
    return null;
  }
  // خانة فارغة أفضل من سعر خاطئ.
  return sure ? best : null;
}

/// الهللات تُكتب غالبًا بخط أصغر على يمين الرقم.
String? _fractionBeside(OcrLine whole, List<OcrLine> lines) {
  for (final l in lines) {
    if (identical(l, whole) || l.height >= whole.height * 0.95) continue;
    final match = _fraction.firstMatch(westernDigits(l.text).replaceAll(_currency, '').trim());
    if (match == null) continue;
    final gap = (l.x - l.width / 2) - (whole.x + whole.width / 2);
    if (l.x > whole.x && gap.abs() < whole.height * 0.6 && (l.y - whole.y).abs() < whole.height * 0.8) {
      return match[1];
    }
  }
  return null;
}

const _notNames = [
  'عرض خاص', 'السعر', 'اسم المنتج', 'كود المنتج', 'الاسعار', 'شامل', 'الضريبه', 'تخفيض', //
  'دائما', 'promotion', 'lowest', 'price', 'regular', 'sale', 'deal', 'piece', 'othaim',
];

String? findName(List<OcrLine> lines) {
  OcrLine? pick(RegExp letters, double minScore) {
    OcrLine? best;
    var most = 4;
    for (final l in lines) {
      final text = normalizeArabic(l.text);
      if (l.score < minScore || _notNames.any(text.contains) || hasWord(text, 'العثيم')) {
        continue;
      }
      final count = letters.allMatches(l.text).length;
      if (count > most) {
        best = l;
        most = count;
      }
    }
    return best;
  }

  final arabic = RegExp('[\u0621-\u064A]'), latin = RegExp('[A-Za-z]');
  // الاسم بلغة الواجهة إن وُجد على البطاقة.
  final line = (isEnglish ? pick(latin, 0.8) : null) ??
      pick(arabic, 0.8) ??
      pick(latin, 0.8) ??
      pick(arabic, 0.6);
  return line?.text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// متجر محفوظ ظهر اسمه على البطاقة، مع السماح بخطأ حرف واحد في القراءة.
String? findStore(List<OcrLine> lines, List<String> savedStores) =>
    matchStore(lines.where((l) => l.isRead).map((l) => l.text).join(' '), savedStores);

String? matchStore(String text, List<String> savedStores) {
  final all = normalizeArabic(text);
  bool seen(String word) => hasWord(all, word);
  for (final store in savedStores) {
    // كلمات عامة لا تميز متجرًا عن آخر.
    final parts = normalizeArabic(store)
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3 && !const ['اسواق', 'متجر', 'هايبر', 'سوبر', 'ماركت'].contains(w));
    if (parts.any(seen)) return store;
  }
  if (seen('othaim') || seen('العثيم')) {
    return savedStores.where((s) => normalizeArabic(s).contains('عثيم')).firstOrNull ?? 'العثيم';
  }
  return null;
}

bool hasWord(String text, String word) => text
    .split(RegExp(r'\s+'))
    .any((w) => w == word || (word.length >= 5 && editDistance(w, word) <= 1));
