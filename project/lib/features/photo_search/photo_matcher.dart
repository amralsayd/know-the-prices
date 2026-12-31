import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/text_utils.dart';
import '../../shared/model_run.dart';
import '../shelf_label/label_parser.dart';

const _side = 224;
const _mean = [0.485, 0.456, 0.406];
const _deviation = [0.229, 0.224, 0.225];

/// بصمة الصورة بنموذج DINOv2: صور المنتج نفسه بصماتها متقاربة.
Future<Float32List> photoVector(ModelRun model, Uint8List image) async {
  final input = await Isolate.run(() => _prepare(image));
  final (output, shape) = await model(input, [1, 3, _side, _side]);
  // أول صف في الناتج يصف الصورة كلها.
  final vector = Float32List.sublistView(output, 0, shape.last);
  final length = sqrt(vector.fold(0.0, (sum, v) => sum + v * v));
  return Float32List.fromList([for (final v in vector) v / length]);
}

Float32List _prepare(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('صورة غير مدعومة');
  final small = img.copyResize(img.bakeOrientation(decoded).convert(numChannels: 3),
      width: _side, height: _side, interpolation: img.Interpolation.average);
  final rgb = small.getBytes(order: img.ChannelOrder.rgb);
  const plane = _side * _side;
  final out = Float32List(3 * plane);
  for (var i = 0; i < plane; i++) {
    for (var c = 0; c < 3; c++) {
      out[c * plane + i] = (rgb[i * 3 + c] / 255 - _mean[c]) / _deviation[c];
    }
  }
  return out;
}

Uint8List vectorToBytes(Float32List v) => Uint8List.fromList(Uint8List.sublistView(v));

Float32List _fromBytes(Uint8List b) => Uint8List.fromList(b).buffer.asFloat32List();

/// أرقام المنتجات من الأقرب للأبعد حسب أشبه صورة لها، مع ترجيح من يظهر اسمه في [text].
List<int> rankProducts(Float32List query, Map<String, int> photos, Map<String, Uint8List> vectors,
    Map<int, String> names,
    {String text = ''}) {
  final scores = <int, double>{};
  for (final MapEntry(key: photo, value: id) in photos.entries) {
    final bytes = vectors[photo];
    if (bytes == null) continue;
    final vector = _fromBytes(bytes);
    var score = 0.0;
    for (var i = 0; i < query.length; i++) {
      score += query[i] * vector[i];
    }
    scores[id] = max(scores[id] ?? -1, score);
  }
  final read = normalizeArabic(text);
  for (final id in {...scores.keys, ...names.keys}) {
    final words = [
      for (final w in normalizeArabic(names[id] ?? '').split(RegExp(r'\s+')))
        if (w.length >= 3) w,
    ];
    if (read.isEmpty || words.isEmpty) continue;
    final share = words.where((w) => hasWord(read, w)).length / words.length;
    // منتج دون صورة محفوظة يظهر إذا كان أغلب اسمه مكتوبًا في الصورة.
    if (scores[id] == null && share < 0.6) continue;
    scores[id] = (scores[id] ?? 0.45) + 0.25 * share;
  }
  return scores.keys.toList()..sort((a, b) => scores[b]!.compareTo(scores[a]!));
}
