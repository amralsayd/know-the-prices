import 'package:mobile_scanner/mobile_scanner.dart';

import '../../domain/barcode.dart';

const _retail = [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE];
const productFormats = [..._retail, BarcodeFormat.code128, BarcodeFormat.code39];

/// الباركود العالمي إن وُجد، وإلا أول كود داخلي.
ScannedCode? bestCode(BarcodeCapture capture) {
  ScannedCode? internal;
  for (final b in capture.barcodes) {
    final value = b.rawValue?.trim() ?? '';
    if (value.isEmpty) continue;
    final global = b.format == BarcodeFormat.upcE ||
        (isGlobalBarcode(value) && (_retail.contains(b.format) || value.length == 13));
    if (global) return ScannedCode(value, isGlobal: true);
    internal ??= ScannedCode(value, isGlobal: false);
  }
  return internal;
}

Future<ScannedCode?> readCodeFromImage(String path) async {
  final controller = MobileScannerController(autoStart: false);
  try {
    final capture = await controller.analyzeImage(path, formats: productFormats);
    return capture == null ? null : bestCode(capture);
  } finally {
    await controller.dispose();
  }
}
