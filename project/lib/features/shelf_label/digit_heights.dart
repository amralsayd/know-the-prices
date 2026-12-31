import 'dart:math';
import 'dart:typed_data';

/// هل آخر خانتين أصغر من بقية الرقم؟ الهللات تُكتب كذلك، وقد تضيع نقطتها عند القراءة.
///
/// [data] صورة السطر بثلاث طبقات، عرض الواحدة [stride]، والنص في أول [width] عمودًا.
bool hasSmallTail(Float32List data, int stride, int width, int height, int digits) {
  if (digits < 3) return false;
  final plane = stride * height;
  final gray = Float32List(width * height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final at = y * stride + x;
      gray[y * width + x] = (data[at] + data[at + plane] + data[at + 2 * plane]) / 3;
    }
  }
  final threshold = _otsu(gray);
  // لون الخلفية هو الغالب على حافة الصورة، فتعمل مع الأرقام الفاتحة والداكنة.
  var light = 0, edge = 0;
  for (var i = 0; i < gray.length; i++) {
    final x = i % width, y = i ~/ width;
    if (x > 0 && x < width - 1 && y > 0 && y < height - 1) continue;
    edge++;
    if (gray[i] > threshold) light++;
  }
  final darkText = light * 2 > edge;
  final ink = Uint8List(gray.length);
  for (var i = 0; i < gray.length; i++) {
    if ((gray[i] <= threshold) == darkText) ink[i] = 1;
  }

  final shapes = <({int left, int right, int height})>[];
  final queue = <int>[];
  for (var start = 0; start < ink.length; start++) {
    if (ink[start] != 1) continue;
    queue
      ..clear()
      ..add(start);
    ink[start] = 0;
    var left = width, right = 0, top = height, bottom = 0;
    for (var i = 0; i < queue.length; i++) {
      final x = queue[i] % width, y = queue[i] ~/ width;
      left = min(left, x);
      right = max(right, x);
      top = min(top, y);
      bottom = max(bottom, y);
      for (final (nx, ny) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]) {
        if (nx < 0 || ny < 0 || nx >= width || ny >= height) continue;
        final n = ny * width + nx;
        if (ink[n] == 1) {
          ink[n] = 0;
          queue.add(n);
        }
      }
    }
    // النقطة والشوائب أقصر من أي خانة.
    if (bottom - top + 1 >= height * 0.28) {
      shapes.add((left: left, right: right, height: bottom - top + 1));
    }
  }
  // الخانات المتجاورة قد تلتصق بعد التصغير، فنقارن مجموعتين: ما قبل الهللات والهللات.
  shapes.sort((a, b) => a.left.compareTo(b.left));
  for (var at = 1; at < shapes.length; at++) {
    final whole = shapes.sublist(0, at), tail = shapes.sublist(at);
    final wholeHeight = whole.map((s) => s.height).reduce(min);
    final tailHeight = tail.map((s) => s.height).reduce(max);
    if (tail.length > 2 || tailHeight >= wholeHeight * 0.8) continue;
    // عرض الخانة الواحدة متقارب في الجزأين، وإلا فالجزء الصغير رمز عملة أو شائبة.
    final wholeDigit = (whole.last.right - whole.first.left + 1) / wholeHeight / (digits - 2);
    final tailDigit = (tail.last.right - tail.first.left + 1) / tailHeight / 2;
    if (tailDigit > wholeDigit * 0.6 && tailDigit < wholeDigit * 2.5) return true;
  }
  return false;
}

/// الحد الذي يفصل لون الأرقام عن لون الخلفية.
double _otsu(Float32List values) {
  final low = values.reduce(min), range = max(values.reduce(max) - low, 1e-6);
  final histogram = List.filled(64, 0);
  for (final v in values) {
    histogram[min(63, ((v - low) / range * 64).floor())]++;
  }
  var sum = 0.0;
  for (var i = 0; i < 64; i++) {
    sum += i * histogram[i];
  }
  var count = 0, below = 0.0, best = -1.0, at = 0;
  for (var i = 0; i < 63; i++) {
    count += histogram[i];
    below += i * histogram[i];
    final rest = values.length - count;
    if (count == 0 || rest == 0) continue;
    final gap = below / count - (sum - below) / rest;
    final spread = count * gap * gap * rest;
    if (spread > best) {
      best = spread;
      at = i;
    }
  }
  return low + (at + 1) / 64 * range;
}
