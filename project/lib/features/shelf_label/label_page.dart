import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/barcode.dart';
import '../../shared/app.dart';
import '../products/code_lookup.dart';
import '../scan/barcode_reader.dart';
import 'label_parser.dart';
import 'label_reader.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// تصوير بطاقة السعر على الرف، ثم فتح المنتج أو نموذج إضافة مملوء بما قُرئ منها.
class LabelPage extends StatefulWidget {
  const LabelPage({super.key});

  @override
  State<LabelPage> createState() => _LabelPageState();
}

class _LabelPageState extends State<LabelPage> {
  bool _reading = false;

  @override
  void initState() {
    super.initState();
    // تجهيز النماذج أثناء التصوير، والخطأ يظهر عند القراءة.
    loadOcrEngine().ignore();
  }

  Future<ScannedCode?> _findCode(String label, String original) async {
    final code = await readCodeFromImage(label);
    if (code != null && code.isGlobal) return code;
    return await readCodeFromImage(original) ?? code;
  }

  Future<void> _read(ImageSource source) async {
    final navigator = Navigator.of(context);
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 2400, maxHeight: 2400);
      if (file == null) return;
      final label = await cropPhoto(file.path, title: tr('حدد بطاقة السعر فقط', 'Select only the price label'), maxSize: 1600);
      if (label == null || !mounted) return;
      setState(() => _reading = true);
      final watch = Stopwatch()..start();
      final stores = [for (final s in await db.allStores()) s.name];
      // الباركود قد يبقى خارج القص، فنبحث عنه في الصورة الأصلية أيضًا.
      final codeSearch = _findCode(label, file.path);
      final engine = await loadOcrEngine();
      final (info, code) = await (
        File(label).readAsBytes().then((bytes) => readLabel(engine, bytes, stores)),
        codeSearch,
      ).wait;
      debugPrint('label read in ${watch.elapsedMilliseconds}ms');
      if (!mounted) return;
      if (code == null && info.name == null && info.price == null) {
        showMessage(context, tr('لم أتمكن من قراءة البطاقة. قرّب الكاميرا وصوّر البطاقة من الأمام.', 'Could not read the label. Move closer and photograph the label from the front.'));
        return;
      }
      final page = await pageForCode(context, code,
          name: info.name, price: info.price, store: info.store,
          analyzedPhoto: file.path, fromLabel: true);
      if (page != null && mounted) {
        await navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => page));
      }
    } catch (e, stack) {
      debugPrint('label reading failed: $e\n$stack');
      if (mounted) showMessage(context, tr('حدث خطأ أثناء قراءة الصورة. حاول مرة أخرى.', 'Something went wrong while reading the photo. Try again.'));
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('بطاقة السعر', 'Price label'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _reading
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text(tr('جارٍ قراءة البطاقة…', 'Reading the label…')),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.document_scanner_outlined, size: 72),
                      const SizedBox(height: 16),
                      Text(
                        tr('صوّر بطاقة السعر من الأمام، ثم حدد البطاقة وحدها بالإطار. '
                        'سيقرأ التطبيق الاسم والسعر والباركود، وتراجعها قبل الحفظ.', 'Photograph the price label from the front, then frame the label alone. The app reads the name, price and barcode, and you check them before saving.'),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: () => _read(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera),
                        label: Text(tr('صوّر البطاقة', 'Photograph label')),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _read(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: Text(tr('من المعرض', 'From gallery')),
                      ),
                    ],
                  ),
          ),
        ),
      );
}
