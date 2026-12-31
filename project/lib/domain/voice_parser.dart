import 'english_numbers.dart';
import 'text_utils.dart';

class SpokenProduct {
  const SpokenProduct({required this.name, this.price, this.store, this.category});
  final String name;
  final double? price;

  /// متجر محفوظ، أو الاسم كما نُطق بعد السعر.
  final String? store;
  final String? category;
}

const _numbers = <String, double>{
  'صفر': 0, 'واحد': 1, 'واحده': 1, 'اثنين': 2, 'اثنان': 2, 'اتنين': 2, 'ثنين': 2, 'تنين': 2, 'اثنا': 2, 'احد': 1, //
  'ثلاثه': 3, 'ثلاث': 3, 'تلاته': 3, 'تلات': 3, 'اربعه': 4, 'ربعه': 4, 'اربع': 4, 'خمسه': 5, 'خمس': 5,
  'سته': 6, 'ست': 6, 'سبعه': 7, 'سبع': 7, 'ثمانيه': 8, 'ثمان': 8, 'ثماني': 8, 'تمانيه': 8,
  'تمنيه': 8, 'تمن': 8, 'تسعه': 9, 'تسع': 9, 'عشره': 10, 'عشر': 10, 'احدعشر': 11, 'احدعش': 11,
  'حداشر': 11, 'اثنعشر': 12, 'اثنعش': 12, 'اتناشر': 12, 'ثلاثتعشر': 13, 'ثلطعش': 13,
  'تلتاشر': 13, 'اربعتعشر': 14, 'اربعطعش': 14, 'اربعتاشر': 14, 'خمستعشر': 15, 'خمسطعش': 15,
  'خمستاشر': 15, 'ستعشر': 16, 'سطعش': 16, 'ستاشر': 16, 'سبعتعشر': 17, 'سبعطعش': 17,
  'سبعتاشر': 17, 'ثمنتعشر': 18, 'ثمنطعش': 18, 'تمنتاشر': 18, 'تسعتعشر': 19, 'تسعطعش': 19,
  'تسعتاشر': 19, 'عشرين': 20, 'عشرون': 20, 'ثلاثين': 30, 'ثلاثون': 30, 'تلاتين': 30,
  'اربعين': 40, 'اربعون': 40, 'خمسين': 50, 'خمسون': 50, 'ستين': 60, 'ستون': 60, 'سبعين': 70,
  'سبعون': 70, 'ثمانين': 80, 'ثمانون': 80, 'تمانين': 80, 'تسعين': 90, 'تسعون': 90, 'ميه': 100,
  'مئه': 100, 'مايه': 100, 'مائه': 100, 'ميتين': 200, 'مئتين': 200, 'مائتين': 200,
  'ثلاثميه': 300, 'ثلاثمائه': 300, 'تلتميه': 300, 'اربعميه': 400, 'اربعمائه': 400,
  'ربعميه': 400, 'خمسميه': 500, 'خمسمائه': 500, 'ستميه': 600, 'ستمائه': 600, 'سبعميه': 700,
  'سبعمائه': 700, 'ثمانميه': 800, 'ثمانمائه': 800, 'تمنميه': 800, 'تسعميه': 900,
  'تسعمائه': 900, 'الف': 1000, 'الفين': 2000,
};
final _numbersByT = {for (final e in _numbers.entries) e.key.replaceAll('ث', 'ت'): e.value};

// الكلمات بعد الصحيحة هي ما يكتبه محرك الصوت خطأً في مكانها، من قياس فعلي على جمل أسعار.
const _fractions = {
  'نص': 0.5, 'نصف': 0.5, 'نس': 0.5, 'نسف': 0.5, 'نصب': 0.5, 'نسب': 0.5, 'نسبه': 0.5, 'نصم': 0.5, //
  'ربع': 0.25, 'روبع': 0.25, 'روبا': 0.25, 'ربا': 0.25, 'ربه': 0.25,
};
const _currencies = {
  'ريال', 'ريالات', 'ريالين', 'جنيه', 'جنيهات', 'درهم', 'دراهم', 'دينار', 'دنانير', //
  'ليره', 'ليرات', 'دولار', 'يورو', 'شيكل', 'اوقيه',
  'riyal', 'riyals', 'rial', 'rials', 'pound', 'pounds', 'dirham', 'dirhams', 'dinar', 'dinars', //
  'dollar', 'dollars', 'euro', 'euros', 'lira', 'liras', 'shekel', 'shekels', 'ouguiya',
  'رياله', 'ريالا', 'ريالن', 'رييال', 'رياال', 'ريل', 'ليال', 'ليالي', 'يال', 'ديال', 'ذيال', 'بيال',
  'غيال', 'جوني', 'جني', 'جينيه',
};
const _cents = {
  'halala', 'halalas', 'piastre', 'piastres', 'piaster', 'piasters', 'cent', 'cents', 'fils', //
  'pence', 'هلله', 'هللات', 'قرش', 'قروش', 'سنت', 'فلس', 'فلوس', 'هلت', 'هلا', 'هلات', 'حلت', 'حلا', 'هالث'};
const _priceWords = {'for', 'at', 'price', 'costs', 'cost', 'ب', 'بسعر', 'سعره', 'سعرها', 'سعر', 'السعر', 'بمبلغ'};
const _units = {
  'kilo', 'kilos', 'kg', 'kilogram', 'kilograms', 'g', 'gram', 'grams', 'liter', 'liters', 'litre', //
  'litres', 'l', 'ml', 'piece', 'pieces', 'pack', 'packs', 'box', 'boxes', 'cm', 'inch', 'watt',
  'كيلو', 'كيلوجرام', 'كجم', 'ك', 'جرام', 'غرام', 'جم', 'لتر', 'ليتر', 'مل', 'ملي', 'حبه', //
  'حبات', 'قطعه', 'قطع', 'علبه', 'علب', 'كيس', 'اكياس', 'كرتون', 'متر', 'بوصه', 'واط',
};
const _leading = {
  'search', 'find', 'look', 'for', 'add', 'new', 'product', 'price', 'how', 'much', 'is', 'the', 'of', //
  'ابحث', 'بحث', 'دور', 'دوري', 'عن', 'علي', 'اضف', 'ضيف', 'اضافه', 'سجل', 'منتج', 'جديد', //
  'عايز', 'اريد', 'ابغي', 'كم', 'بكم', 'بكام', 'سعر', 'السعر', 'اشتريت', 'لقيت', 'لو', 'سمحت',
};
const _places = {'from', 'at', 'in', 'من', 'في', 'عند'};
const _categoryWords = {'category', 'section', 'قسم', 'تصنيف', 'فئه'};

class _Span {
  const _Span(this.start, this.end, this.value, this.rank);
  final int start, end, rank;
  final double value;
}

/// يفهم جملة مثل «حليب المراعي بستة ريال ونص من بنده».
/// [findStore] يعيد متجرًا محفوظًا يظهر اسمه في النص. [smallUnit] عدد الوحدات الصغرى في العملة.
SpokenProduct parseSpoken(String text,
    {required String? Function(String text) findStore,
    List<String> categories = const [],
    int smallUnit = 100}) {
  final words = westernDigits(englishNumbers(text))
      .replaceAll(RegExp(r'[؟?!،؛;]|,(?!\d)|\.(?!\d)'), ' ')
      // «6ريال» تُفصل، والكسر العشري يبقى.
      .replaceAllMapped(RegExp(r'(\d)([\u0621-\u064A])'), (m) => '${m[1]} ${m[2]}')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  final plain = words.map(normalizeArabic).toList();
  final used = List.filled(words.length, false);
  void use(int from, int to) => used.fillRange(from, to, true);

  final price = _findPrice(plain, smallUnit);
  if (price != null) use(price.start, price.end);

  String? category;
  for (var i = 0; i < plain.length - 1 && category == null; i++) {
    if (used[i] || !_categoryWords.contains(plain[i])) continue;
    for (final c in categories) {
      final parts = normalizeArabic(c).split(RegExp(r'\s+'));
      final end = i + 1 + parts.length;
      if (end <= plain.length && plain.sublist(i + 1, end).join(' ') == parts.join(' ')) {
        category = c;
        use(i, end);
        break;
      }
    }
  }

  String? store;
  for (var i = 0; i < plain.length - 1; i++) {
    if (used[i] || !_places.contains(plain[i])) continue;
    var end = i + 1;
    while (end < plain.length && !used[end]) {
      end++;
    }
    if (end == i + 1) continue;
    final said = words.sublist(i + 1, end).join(' ');
    final saved = findStore(said);
    if (saved == null && !(price != null && i >= price.end)) continue;
    store = saved ?? said;
    use(i, end);
    break;
  }

  for (var i = 0; i < plain.length && (used[i] || _leading.contains(plain[i])); i++) {
    used[i] = true;
  }
  final name = [
    for (final (i, w) in words.indexed)
      if (!used[i]) w,
  ].join(' ');
  return SpokenProduct(name: name, price: price?.value, store: store, category: category);
}

_Span? _findPrice(List<String> words, int smallUnit) {
  _Span? best;
  for (var i = 0; i < words.length; i++) {
    var start = i, rank = 0;
    var number = _number(words, i);
    if (number == null && words[i].length > 1 && words[i].startsWith('ب')) {
      // «بستة» و«ب6».
      number = _number([words[i].substring(1), ...words.skip(i + 1)], 0, offset: i);
      if (number != null) rank = 2;
    }
    if (number == null) continue;
    var (value, end) = number;
    final hasUnit = end < words.length && _units.contains(words[end]);
    if (end < words.length && _currencies.contains(words[end])) {
      rank = 3;
      end++;
      if (end < words.length && const {'سعودي', 'مصري', 'كويتي', 'قطري'}.contains(words[end])) end++;
      final fraction = _fraction(words, end);
      if (fraction != null) {
        value += fraction.$1;
        end = fraction.$2;
      } else if (end < words.length && words[end].startsWith('و')) {
        final alone = words[end] == 'و';
        final cents = alone
            ? _number(words, end + 1, cents: true)
            : _number([words[end].substring(1), ...words.skip(end + 1)], 0, offset: end, cents: true);
        if (cents != null && cents.$2 < words.length && _cents.contains(words[cents.$2])) {
          value += cents.$1 / smallUnit;
          end = cents.$2 + 1;
        }
      }
    } else if (hasUnit) {
      i = end;
      continue;
    } else if (start > 0 && _priceWords.contains(words[start - 1])) {
      rank = 2;
    } else if (rank == 0 && end == words.length && start > 0) {
      rank = 1;
    }
    if (rank == 0) {
      i = end - 1;
      continue;
    }
    if (start > 0 && _priceWords.contains(words[start - 1])) start--;
    if (value > 0 && (best == null || rank >= best.rank)) best = _Span(start, end, value, rank);
    i = end - 1;
  }
  return best;
}

/// يقرأ عددًا يبدأ عند [i]، ويعيد قيمته وموضع الكلمة التالية.
(double, int)? _number(List<String> words, int i, {int offset = 0, bool cents = false}) {
  double? one(String w) =>
      _numbers[w] ??
      // «تلاثين» و«ثلاتة»: خلط الثاء والتاء.
      _numbersByT[w.replaceAll('ث', 'ت')] ??
      // «خمسينة» و«تسعيني» بحركة آخر الكلمة.
      (w.length > 5 && RegExp('ين[هيا]\$').hasMatch(w)
          ? _numbers[w.substring(0, w.length - 1)]
          : RegExp(r'^\d').hasMatch(w)
              ? parsePrice(w)
              : null);
  // «خمسة عشر» كلمتان.
  bool ten(int at) => at < words.length && const {'عشر', 'عشره', 'عشرا', 'عشري'}.contains(words[at]);
  if (i >= words.length) return null;
  var value = one(words[i]);
  if (value == null) return null;
  var end = i + 1;
  if (value < 10 && ten(end)) {
    value += 10;
    end++;
  }
  var last = value;
  while (end < words.length) {
    final w = words[end];
    // «خمسة وعشرين» و«خمسة و عشرين».
    final joined = w.length > 1 && w.startsWith('و') ? one(w.substring(1)) : null;
    final apart = w == 'و' && end + 1 < words.length ? one(words[end + 1]) : null;
    final next = joined ?? apart;
    var after = end + (joined != null ? 1 : 2);
    if (next == null || !_combines(last, next)) break;
    final teen = next < 10 && ten(after);
    if (teen) after++;
    // «ستة وخمسين هللة» جزء من العملة الصغرى وليس من العدد.
    if (!cents && after < words.length && _cents.contains(words[after])) break;
    value = value! + next + (teen ? 10 : 0);
    last = next;
    end = after;
  }
  // «ثلاثة آلاف» و«خمسة ألف».
  if (end < words.length && const {'الاف', 'الف'}.contains(words[end])) {
    value = value! * 1000;
    end++;
  }
  final fraction = _fraction(words, end);
  if (fraction != null) {
    value = value! + fraction.$1;
    end = fraction.$2;
  }
  return (value!, end + offset);
}

bool _combines(double a, double b) =>
    (a < 10 && b >= 20 && b < 100) || (a >= 100 && b < a) || (a >= 1000 && b < 1000);

/// «ونص» و«و ربع» و«إلا ربع».
(double, int)? _fraction(List<String> words, int i) {
  if (i >= words.length) return null;
  final w = words[i];
  if (w.startsWith('و') && _fractions.containsKey(w.substring(1))) {
    return (_fractions[w.substring(1)]!, i + 1);
  }
  if (i + 1 < words.length && (w == 'و' || w == 'الا')) {
    final f = _fractions[words[i + 1]];
    if (f != null) return (w == 'و' ? f : -f, i + 2);
  }
  return null;
}
