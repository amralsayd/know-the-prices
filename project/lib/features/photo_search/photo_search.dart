import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../data/database.dart';
import '../../shared/app.dart';
import '../../shared/model_run.dart';
import '../../shared/onnx.dart';
import '../addons/addon.dart';
import '../shelf_label/label_parser.dart';
import '../shelf_label/label_reader.dart';
import 'photo_matcher.dart';

Future<ModelRun>? _model;

/// يفتح النموذج مرة واحدة عند أول استخدام، بعد تحميل خاصية الصور.
Future<ModelRun> loadPhotoModel() async {
  try {
    return await (_model ??= loadModelFile(photoAddon.file.path));
  } catch (_) {
    _model = null;
    rethrow;
  }
}

void unloadPhotoModel() => _model = null;

class PhotoResult {
  const PhotoResult(this.products, this.info);
  final List<ProductSummary> products;

  /// الاسم والسعر المقروءان من الصورة، مثل إعلان في مجلة.
  final LabelInfo info;
}

/// أقرب المنتجات المحفوظة للصورة. [onProgress] لتجهيز الصور الجديدة قبل أول بحث.
/// دون خاصية الصور يكون البحث بالنص المكتوب في الصورة فقط.
Future<PhotoResult> searchByPhoto(String path, List<ProductSummary> products,
    {void Function(int done, int total)? onProgress}) async {
  final watch = Stopwatch()..start();
  final model = photoAddon.isReady ? await loadPhotoModel() : null;
  final photos = await db.allProductPhotos();
  final vectors = model == null ? <String, Uint8List>{} : await db.photoVectorMap();
  await db.deletePhotoVectors(vectors.keys.where((v) => !photos.containsKey(v)).toList());
  final missing = [
    if (model != null)
      for (final v in photos.keys)
        if (!vectors.containsKey(v)) v,
  ];
  for (final (i, photo) in missing.indexed) {
    onProgress?.call(i, missing.length);
    try {
      final bytes = await File(p.join(photosDir.path, photo)).readAsBytes();
      final vector = vectorToBytes(await photoVector(model!, bytes));
      await db.savePhotoVector(photo, vector);
      vectors[photo] = vector;
    } catch (e) {
      debugPrint('photo skipped: $e');
    }
  }
  onProgress?.call(missing.length, missing.length);

  final Uint8List image = await File(path).readAsBytes();
  final query = model == null ? Float32List(0) : await photoVector(model, image);
  var text = '';
  var info = const LabelInfo();
  try {
    final lines = await (await loadOcrEngine()).read(image);
    final price = findPrice(lines);
    // رقم دون كسور قد يكون وزنًا أو رقم صفحة، فلا نعتبره سعرًا.
    info = LabelInfo(
        name: findName(lines), price: price != null && price.hasDecimals ? price.value : null);
    text = lines.where((l) => l.isRead).map((l) => l.text).join(' ');
  } catch (e) {
    // النص عامل مساعد، والبحث بالشكل يكفي دونه.
    debugPrint('photo text skipped: $e');
  }
  final byId = {for (final s in products) s.product.id: s};
  final ranked = rankProducts(
      query, photos, vectors, {for (final s in products) s.product.id: s.product.name},
      text: text);
  debugPrint('photo search in ${watch.elapsedMilliseconds}ms, ${missing.length} new photos');
  return PhotoResult([for (final id in ranked) ?byId[id]].take(5).toList(), info);
}
