import 'package:flutter/services.dart';

import '../../shared/onnx.dart';
import 'ocr_engine.dart';

Future<OcrEngine>? _engine;

/// يحمّل النماذج مرة واحدة عند أول استخدام.
Future<OcrEngine> loadOcrEngine() async {
  try {
    return await (_engine ??= _load());
  } catch (_) {
    _engine = null;
    rethrow;
  }
}

Future<OcrEngine> _load() async {
  final detect = await loadModel('assets/ocr/det.onnx');
  final recognize = await loadModel('assets/ocr/rec_ar.onnx');
  final characters = await rootBundle.loadString('assets/ocr/rec_ar.txt');
  return OcrEngine(
      detect: detect, recognize: recognize, characters: characters.split('\n'));
}
