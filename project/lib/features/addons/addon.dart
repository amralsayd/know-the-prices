import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import '../../domain/language.dart';

/// مجلد ملفات الخصائص الإضافية، ويُضبط عند بدء التطبيق.
late Directory addonsDir;

/// خاصية اختيارية يحمّل المستخدم ملفها بموافقته، ثم تعمل دون إنترنت.
class Addon {
  const Addon({
    required this.title,
    required this.purpose,
    required this.fileName,
    required this.url,
    required this.bytes,
    required this.sha256,
    required this.about,
    required this.developer,
    required this.license,
    required this.library,
    required this.links,
  });
  final String title;
  final String purpose;
  final String fileName;
  final String url;
  final int bytes;
  final String sha256;

  /// معلومات المصدر التي يراها المستخدم قبل التحميل.
  final String about;
  final String developer;
  final String license;
  final String library;

  /// اسم كل رابط وعنوانه.
  final List<(String, String)> links;

  /// اسم الملف كما هو عند المصدر.
  String get sourceName => url.split('/').last;

  File get file => File(p.join(addonsDir.path, fileName));
  File get _partial => File('${file.path}.part');

  bool get isReady => file.existsSync();

  /// ما وصل من تحميل لم يكتمل.
  int get partialBytes => _partial.existsSync() ? _partial.lengthSync() : 0;

  Future<void> remove() async {
    for (final f in [file, _partial]) {
      if (await f.exists()) await f.delete();
    }
  }

  /// يكمل من حيث توقف، ولا يعتمد الملف إلا بعد مطابقة بصمته. إغلاق [client] يوقف التحميل.
  Future<void> download(http.Client client, void Function(int received) onProgress) async {
    await addonsDir.create(recursive: true);
    if (partialBytes < bytes) {
      final start = partialBytes;
      final request = http.Request('GET', Uri.parse(url));
      if (start > 0) request.headers['range'] = 'bytes=$start-';
      final response = await client.send(request).timeout(const Duration(seconds: 30));
      final resumed = response.statusCode == 206;
      if (!resumed && response.statusCode != 200) {
        throw HttpException('status ${response.statusCode}');
      }
      var received = resumed ? start : 0;
      final out = _partial.openWrite(mode: resumed ? FileMode.append : FileMode.write);
      try {
        await out.addStream(response.stream.timeout(const Duration(seconds: 30)).map((chunk) {
          received += chunk.length;
          onProgress(received);
          return chunk;
        }));
      } finally {
        await out.close();
      }
    }
    final digest = await sha256Of(_partial);
    if (digest != sha256) {
      // الملف الناقص يُكمل في المرة التالية، والتالف يبدأ من جديد.
      if (partialBytes >= bytes) await _partial.delete();
      throw const FileSystemException('checksum mismatch');
    }
    await _partial.rename(file.path);
  }
}

Future<String> sha256Of(File file) async => (await sha256.bind(file.openRead()).first).toString();

Addon get voiceAddon => Addon(
  title: tr('البحث والإضافة بالصوت', 'Voice search and entry'),
  purpose: tr('تقول اسم المنتج وسعره بالعربية بدل الكتابة. صوتك يُحلل على جوالك ولا يُرسل.', 'Say the product name and price instead of typing. Your voice is analysed on your phone and never sent.'),
  fileName: 'whisper-base-q5_1.bin',
  url: 'https://huggingface.co/ggerganov/whisper.cpp/resolve/'
      '5359861c739e955e79d9a303bcbc70fb988958b1/ggml-base-q5_1.bin',
  bytes: 59707625,
  sha256: '422f1ae452ade6f30a004d7e5c6a43195e4433bc370bf23fac9cc591f01a8898',
  about: tr('نموذج Whisper base لتحويل الكلام إلى نص بلغات كثيرة منها العربية، بنسخة مضغوطة.', 'Whisper base, a model that turns speech into text in many languages including Arabic and English, in a compressed version.'),
  developer: tr('شركة OpenAI، والنسخة المضغوطة من مشروع whisper.cpp', 'OpenAI. The compressed version is by the whisper.cpp project'),
  license: tr('رخصة MIT، مجاني ومفتوح المصدر', 'MIT license, free and open source'),
  library: tr('مكتبة whisper.cpp، موجودة داخل التطبيق ولا تُحمّل', 'whisper.cpp, included in the app and not downloaded'),
  links: [
    (tr('صفحة الملف', 'File page'), 'https://huggingface.co/ggerganov/whisper.cpp/blob/5359861c739e955e79d9a303bcbc70fb988958b1/ggml-base-q5_1.bin'),
    (tr('النموذج الأصلي', 'Original model'), 'https://github.com/openai/whisper'),
    (tr('مكتبة التشغيل', 'Library that runs it'), 'https://github.com/ggml-org/whisper.cpp'),
  ],
);

Addon get photoAddon => Addon(
  title: tr('البحث بشكل المنتج', 'Search by product look'),
  purpose: tr('يجد منتجك المحفوظ من صورته أو من مجلة إعلانات. صورك تُحلل على جوالك ولا تُرسل.', 'Finds your saved product from its photo or from a flyer. Your photos are analysed on your phone and never sent.'),
  fileName: 'dinov2-small.onnx',
  url: 'https://huggingface.co/onnx-community/dinov2-small/resolve/'
      '8b1f705a3a7f6f062f6bdd21986c1583d3ef105d/onnx/model_quantized.onnx',
  bytes: 24446700,
  sha256: 'c179f8f7f592449c4c1bca4cd124a7538021428c5ffb89afde9503935b197efb',
  about: tr('نموذج DINOv2 small لمقارنة الصور حسب الشكل، بنسخة مضغوطة.', 'DINOv2 small, a model that compares images by appearance, in a compressed version.'),
  developer: tr('شركة Meta، والنسخة المضغوطة من مجموعة onnx-community', 'Meta. The compressed version is by the onnx-community group'),
  license: tr('رخصة النموذج الأصلي Apache 2.0، مجاني ومفتوح المصدر', 'Original model: Apache 2.0 license, free and open source'),
  library: tr('مكتبة ONNX Runtime من Microsoft، موجودة داخل التطبيق ولا تُحمّل', 'ONNX Runtime by Microsoft, included in the app and not downloaded'),
  links: [
    (tr('صفحة الملف', 'File page'), 'https://huggingface.co/onnx-community/dinov2-small/blob/8b1f705a3a7f6f062f6bdd21986c1583d3ef105d/onnx/model_quantized.onnx'),
    (tr('النموذج الأصلي', 'Original model'), 'https://github.com/facebookresearch/dinov2'),
    (tr('مكتبة التشغيل', 'Library that runs it'), 'https://github.com/microsoft/onnxruntime'),
  ],
);

List<Addon> get addons => [voiceAddon, photoAddon];

String megabytes(int bytes) => tr('${(bytes / 1000000).round()} ميجابايت', '${(bytes / 1000000).round()} MB');
