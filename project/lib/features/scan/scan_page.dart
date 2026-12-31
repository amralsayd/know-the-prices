import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../domain/barcode.dart';
import '../../domain/text_utils.dart';
import 'barcode_reader.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// يعيد [ScannedCode] مقروءًا بالكاميرا أو مكتوبًا يدويًا.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _controller = MobileScannerController(formats: productFormats);
  final _manual = TextEditingController();
  bool _done = false;
  Timer? _internalWait;

  void _finish(ScannedCode code) {
    if (_done || !mounted) return;
    _done = true;
    Navigator.pop(context, code);
  }

  void _finishManual(String text) {
    final value = westernDigits(text.trim());
    if (value.isNotEmpty) _finish(ScannedCode(value, isGlobal: isGlobalBarcode(value)));
  }

  /// بطاقة الرف قد تحمل كودين، فننتظر العالمي قليلًا قبل قبول الكود الداخلي.
  void _onDetect(BarcodeCapture capture) {
    final code = bestCode(capture);
    if (code == null) return;
    if (code.isGlobal) return _finish(code);
    _internalWait ??= Timer(const Duration(milliseconds: 1500), () => _finish(code));
  }

  @override
  void dispose() {
    _internalWait?.cancel();
    _controller.dispose();
    _manual.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: AppTitle(tr('صوّر الباركود', 'Scan barcode')),
          actions: [
            IconButton(
              tooltip: tr('الإضاءة', 'Flash'),
              icon: const Icon(Icons.flashlight_on),
              onPressed: _controller.toggleTorch,
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
                errorBuilder: (_, error) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      error.errorCode == MobileScannerErrorCode.permissionDenied
                          ? tr('اسمح للتطبيق باستخدام الكاميرا من إعدادات الجوال، أو اكتب الرقم بالأسفل.', 'Allow the app to use the camera in your phone\'s settings, or type the number below.')
                          : tr('تعذر تشغيل الكاميرا. اكتب الرقم بالأسفل.', 'Could not start the camera. Type the number below.'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _manual,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _finishManual,
                  decoration: InputDecoration(
                    labelText: tr('أو اكتب رقم الباركود', 'Or type the barcode number'),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.check),
                      onPressed: () => _finishManual(_manual.text),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
