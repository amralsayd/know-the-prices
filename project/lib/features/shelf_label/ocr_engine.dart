import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/text_utils.dart';
import '../../shared/model_run.dart';
import 'digit_heights.dart';

class OcrLine {
  const OcrLine(this.text, this.score, this.x, this.y, this.width, this.height,
      {this.smallTail = false});
  final String text;
  final double score;

  /// الأسطر غير المقروءة تبقى في النتيجة، لأن مكانها وحجمها يفيدان في الحكم على السعر.
  bool get isRead => text.isNotEmpty && score >= 0.5;

  /// مركز السطر وأبعاده ببكسل الصورة.
  final double x, y, width, height;

  /// رقم آخر خانتين فيه أصغر من بقيته، أي أنهما هللات ضاعت نقطتها.
  final bool smallTail;
}

class _Box {
  const _Box(this.cx, this.cy, this.ux, this.uy, this.w, this.h);
  final double cx, cy;

  /// اتجاه السطر من اليسار لليمين.
  final double ux, uy;
  final double w, h;
}

class _Pixels {
  const _Pixels(this.rgb, this.width, this.height);
  final Uint8List rgb;
  final int width, height;
}

/// قراءة النص بنماذج PaddleOCR: نموذج يحدد أماكن الأسطر، ونموذج يقرأ كل سطر.
class OcrEngine {
  const OcrEngine({required this.detect, required this.recognize, required this.characters});
  final ModelRun detect;
  final ModelRun recognize;

  /// حروف نموذج القراءة بترتيبها.
  final List<String> characters;

  /// [shortSide] أقل طول للضلع القصير عند البحث عن الأسطر.
  Future<List<OcrLine>> read(Uint8List imageBytes, {int shortSide = 480}) async {
    final (pixels, input, w, h) = await Isolate.run(() => _prepare(imageBytes, shortSide));
    final (map, shape) = await detect(input, [1, 3, h, w]);
    final mapH = shape[2], mapW = shape[3];
    final boxes = await Isolate.run(
        () => _findBoxes(map, mapW, mapH, pixels.width / mapW, pixels.height / mapH));
    final crops = await Isolate.run(() => [for (final b in boxes) _crop(pixels, b)]);
    final lines = <OcrLine>[];
    for (final (i, (data, width)) in crops.indexed) {
      final (out, s) = await recognize(data, [1, 3, _lineHeight, width]);
      final (text, score) = _decode(out, s[1], s[2]);
      final b = boxes[i];
      final digits = _digits.firstMatch(westernDigits(text))?[1]!.length ?? 0;
      lines.add(OcrLine(text, score, b.cx, b.cy, b.w, b.h,
          smallTail: hasSmallTail(data, width, _textWidth(b), _lineHeight, digits)));
    }
    return lines;
  }

  (String, double) _decode(Float32List out, int steps, int classes) {
    final raw = <String>[];
    var last = 0;
    var total = 0.0;
    for (var t = 0; t < steps; t++) {
      var best = 0;
      final row = t * classes;
      for (var c = 1; c < classes; c++) {
        if (out[row + c] > out[row + best]) best = c;
      }
      if (best != 0 && best != last) {
        raw.add(best <= characters.length ? characters[best - 1] : ' ');
        total += out[row + best];
      }
      last = best;
    }
    if (raw.isEmpty) return ('', 0);
    return (visualToLogical(raw.join()).trim(), total / raw.length);
  }
}

const _lineHeight = 48;
final _digits = RegExp(r'^\D*(\d{3,5})\D*$');

int _textWidth(_Box b) => max(8, (_lineHeight * b.w / b.h).ceil());
final _arabic = RegExp('[\u0600-\u065F\u066E-\u06EF\uFB50-\uFEFC]');

/// النموذج يعيد الحروف كما تظهر من اليسار لليمين، فنعكس النص العربي ونبقي الأرقام واللاتيني.
String visualToLogical(String visual) {
  if (!_arabic.hasMatch(visual)) return visual;
  final reversed = String.fromCharCodes(visual.runes.toList().reversed);
  return reversed.replaceAllMapped(
      RegExp(r'[0-9A-Za-z\u0660-\u0669]+(?:[.,:/٫-][0-9A-Za-z\u0660-\u0669]+)*'),
      (m) => String.fromCharCodes(m[0]!.runes.toList().reversed));
}

(_Pixels, Float32List, int, int) _prepare(Uint8List bytes, int shortSide) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('صورة غير مدعومة');
  var image = img.bakeOrientation(decoded).convert(numChannels: 3);
  final longest = max(image.width, image.height);
  // قياس الصور الحقيقية: 1000 أدق وأسرع من 1600، لأن الأرقام الكبيرة جدًا تُقرأ خطأ.
  final scale = 1000 / longest;
  if (scale != 1) {
    image = img.copyResize(image,
        width: (image.width * scale).round(),
        height: (image.height * scale).round(),
        interpolation: scale > 1 ? img.Interpolation.cubic : img.Interpolation.average);
  }
  final pixels =
      _Pixels(image.getBytes(order: img.ChannelOrder.rgb), image.width, image.height);
  final up = max(1.0, shortSide / min(image.width, image.height));
  final fit = min(up, 1600 / max(image.width, image.height));
  int round32(double v) => max(32, (v / 32).round() * 32);
  final w = round32(image.width * fit), h = round32(image.height * fit);
  final sx = image.width / w, sy = image.height / h;
  final out = Float32List(3 * w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      _sample(pixels, (x + 0.5) * sx - 0.5, (y + 0.5) * sy - 0.5, out, y * w + x, w * h);
    }
  }
  return (pixels, out, w, h);
}

/// قراءة لون بين البكسلات، وكتابته بترتيب BGR وبمدى من -1 إلى 1 كما تتوقع النماذج.
void _sample(_Pixels p, double x, double y, Float32List out, int at, int plane) {
  final cx = x.clamp(0.0, p.width - 1.0), cy = y.clamp(0.0, p.height - 1.0);
  final x0 = cx.floor(), y0 = cy.floor();
  final x1 = min(x0 + 1, p.width - 1), y1 = min(y0 + 1, p.height - 1);
  final fx = cx - x0, fy = cy - y0;
  final a = (y0 * p.width + x0) * 3, b = (y0 * p.width + x1) * 3;
  final c = (y1 * p.width + x0) * 3, d = (y1 * p.width + x1) * 3;
  for (var ch = 0; ch < 3; ch++) {
    final top = p.rgb[a + ch] * (1 - fx) + p.rgb[b + ch] * fx;
    final bottom = p.rgb[c + ch] * (1 - fx) + p.rgb[d + ch] * fx;
    out[at + (2 - ch) * plane] = (top * (1 - fy) + bottom * fy) / 127.5 - 1;
  }
}

List<_Box> _findBoxes(Float32List map, int w, int h, double sx, double sy) {
  final mask = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (map[y * w + x] <= 0.3) continue;
      // توسيع بسيط يصل الأجزاء المتجاورة من السطر.
      for (var dy = 0; dy < 2 && y + dy < h; dy++) {
        for (var dx = 0; dx < 2 && x + dx < w; dx++) {
          mask[(y + dy) * w + x + dx] = 1;
        }
      }
    }
  }
  final boxes = <_Box>[];
  final queue = <int>[];
  for (var start = 0; start < mask.length; start++) {
    if (mask[start] != 1) continue;
    queue
      ..clear()
      ..add(start);
    mask[start] = 2;
    final left = <int, int>{}, right = <int, int>{};
    var sum = 0.0;
    for (var i = 0; i < queue.length; i++) {
      final at = queue[i], x = at % w, y = at ~/ w;
      sum += map[at];
      left[y] = min(left[y] ?? x, x);
      right[y] = max(right[y] ?? x, x);
      for (var ny = max(0, y - 1); ny <= min(h - 1, y + 1); ny++) {
        for (var nx = max(0, x - 1); nx <= min(w - 1, x + 1); nx++) {
          final n = ny * w + nx;
          if (mask[n] == 1) {
            mask[n] = 2;
            queue.add(n);
          }
        }
      }
    }
    if (queue.length < 20 || sum / queue.length < 0.5) continue;
    final points = [
      for (final e in left.entries) Point(e.value * sx, e.key * sy),
      for (final e in right.entries) Point((e.value + 1) * sx, (e.key + 1) * sy),
    ];
    final box = _minAreaBox(points);
    if (box.w < 4 || box.h < 4) continue;
    final grow = box.w * box.h * 1.6 / (2 * (box.w + box.h));
    boxes.add(_Box(box.cx, box.cy, box.ux, box.uy, box.w + 2 * grow, box.h + 2 * grow));
  }
  return boxes;
}

List<Point<double>> _hull(List<Point<double>> points) {
  final p = [...points]
    ..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
  double cross(Point<double> o, Point<double> a, Point<double> b) =>
      (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);
  List<Point<double>> half(Iterable<Point<double>> source) {
    final out = <Point<double>>[];
    for (final q in source) {
      while (out.length >= 2 && cross(out[out.length - 2], out.last, q) <= 0) {
        out.removeLast();
      }
      out.add(q);
    }
    return out..removeLast();
  }

  return [...half(p), ...half(p.reversed)];
}

_Box _minAreaBox(List<Point<double>> points) {
  final hull = _hull(points);
  _Box? best;
  for (var i = 0; i < hull.length; i++) {
    final a = hull[i], b = hull[(i + 1) % hull.length];
    final length = a.distanceTo(b);
    if (length == 0) continue;
    var ux = (b.x - a.x) / length, uy = (b.y - a.y) / length;
    if (ux.abs() < uy.abs()) (ux, uy) = (uy, -ux);
    if (ux < 0) (ux, uy) = (-ux, -uy);
    var u0 = double.infinity, u1 = -double.infinity, v0 = double.infinity, v1 = -double.infinity;
    for (final p in hull) {
      final u = p.x * ux + p.y * uy, v = -p.x * uy + p.y * ux;
      u0 = min(u0, u);
      u1 = max(u1, u);
      v0 = min(v0, v);
      v1 = max(v1, v);
    }
    final w = u1 - u0, h = v1 - v0;
    if (best == null || w * h < best.w * best.h) {
      final u = (u0 + u1) / 2, v = (v0 + v1) / 2;
      best = _Box(u * ux - v * uy, u * uy + v * ux, ux, uy, w, h);
    }
  }
  return best!;
}

/// يقص السطر معدول الميل بارتفاع ثابت، ويعيد البيانات والعرض.
(Float32List, int) _crop(_Pixels p, _Box b) {
  final textWidth = _textWidth(b);
  final width = max(320, textWidth);
  final plane = width * _lineHeight;
  final out = Float32List(3 * plane);
  for (var y = 0; y < _lineHeight; y++) {
    final v = ((y + 0.5) / _lineHeight - 0.5) * b.h;
    for (var x = 0; x < textWidth; x++) {
      final u = ((x + 0.5) / textWidth - 0.5) * b.w;
      _sample(p, b.cx + u * b.ux - v * b.uy, b.cy + u * b.uy + v * b.ux, out, y * width + x, plane);
    }
  }
  return (out, width);
}
