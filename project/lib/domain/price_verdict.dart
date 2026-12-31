import 'language.dart';

/// الحكم على سعر بمقارنته بوسيط الأسعار السابقة. النسب قيم بداية تُضبط بعد التجربة.
enum Verdict {
  excellent('فرصة، سعر ممتاز', 'Bargain, excellent price'),
  low('سعر منخفض', 'Low price'),
  fair('سعر مناسب', 'Fair price'),
  high('سعر غالٍ', 'High price'),
  veryHigh('غالٍ جدًا', 'Very expensive');

  const Verdict(this._arabic, this._english);
  final String _arabic, _english;
  String get label => tr(_arabic, _english);
}

const verdictWindow = Duration(days: 180);

class VerdictResult {
  const VerdictResult(this.verdict, this.median, this.count);
  final Verdict verdict;
  final double median;
  final int count;

  bool get fewData => count < 3;
}

/// [previous] أسعار المنتج السابقة بالعملة نفسها خلال [verdictWindow].
VerdictResult? judgePrice(double price, List<double> previous) {
  if (previous.isEmpty) return null;
  final sorted = [...previous]..sort();
  final mid = sorted.length ~/ 2;
  final median = sorted.length.isOdd ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
  // التقريب يمنع أخطاء الكسور العشرية عند حدود النسب.
  final percent = ((price - median) / median * 10000).round() / 100;
  final verdict = switch (percent) {
    <= -20 => Verdict.excellent,
    < -5 => Verdict.low,
    <= 5 => Verdict.fair,
    <= 20 => Verdict.high,
    _ => Verdict.veryHigh,
  };
  return VerdictResult(verdict, median, sorted.length);
}
