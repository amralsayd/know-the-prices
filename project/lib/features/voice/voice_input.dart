import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:whisper_ggml/whisper_ggml.dart';

import '../../domain/text_utils.dart';
import '../../domain/voice_parser.dart';
import '../../shared/app.dart';
import '../addons/addon.dart';
import '../addons/addon_sheet.dart';
import '../shelf_label/label_parser.dart';
import '../../domain/language.dart';

/// يسجل جملة بلغة الواجهة ويعيد نصها. التعرف يتم على الجوال، بعد تحميل خاصية الصوت.
Future<String?> listenToSpeech(BuildContext context, {required String example}) async {
  if (!await ensureAddon(context, voiceAddon) || !context.mounted) return null;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _VoiceSheet(example),
  );
}

/// يفهم الجملة بالاستعانة بالمتاجر والتصنيفات المحفوظة.
Future<SpokenProduct> understand(String text) async {
  final stores = [for (final s in await db.allStores()) s.name];
  final categories = {
    for (final c in await db.watchCategories().first) categoryLabel(c.name): c.name,
  };
  const thousands = {'KWD', 'BHD', 'JOD', 'OMR', 'IQD', 'TND', 'LYD'};
  final spoken = parseSpoken(
    text,
    findStore: (said) => matchStore(said, stores),
    categories: categories.keys.toList(),
    smallUnit: thousands.contains(country.currency) ? 1000 : 100,
  );
  return SpokenProduct(
      name: spoken.name,
      price: spoken.price,
      store: spoken.store,
      category: categories[spoken.category]);
}

/// كلمات متوقعة تساعد المحرك: أحدث منتجاتك ومتاجرك، ثم مثال لطريقة قول السعر.
String speechPrompt(Iterable<String> products, Iterable<String> stores, String currency) {
  final names = StringBuffer();
  for (final n in [...stores.take(6), ...products]) {
    // المحرك يقبل نحو 200 مقطع، والزائد يزيح المثال الأخير.
    if (names.length + n.length > 260) break;
    names.write(tr('$n، ', '$n, '));
  }
  return tr('قائمة مشتريات: $namesحليب بستة $currency ونص، زيت باثنين وعشرين $currency.', 'Shopping list: ${names}milk for 6.50 $currency, oil for 22 $currency.');
}

enum _State { starting, listening, thinking, failed }

class _VoiceSheet extends StatefulWidget {
  const _VoiceSheet(this.example);
  final String example;

  @override
  State<_VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<_VoiceSheet> {
  static const _longest = Duration(seconds: 15);
  static const _tick = Duration(milliseconds: 200);
  final _recorder = AudioRecorder();
  StreamSubscription<Amplitude>? _levels;
  _State _state = _State.starting;
  String _message = '';
  double _level = 0;

  /// أهدأ مستوى سُمع، وبه نميز الكلام عن ضوضاء المكان.
  double _quiet = 0;
  bool _heard = false;
  int _silentTicks = 0, _ticks = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _levels?.cancel();
    // الإلغاء يحذف التسجيل إذا أُغلقت النافذة قبل انتهائه.
    _recorder.cancel().whenComplete(_recorder.dispose);
    super.dispose();
  }

  void _set(_State state, [String message = '']) {
    if (mounted) {
      setState(() {
        _state = state;
        _message = message;
      });
    }
  }

  Future<void> _start() async {
    _set(_State.starting);
    try {
      if (!await _recorder.hasPermission()) {
        return _set(_State.failed, tr('اسمح للتطبيق باستخدام الميكروفون من إعدادات الجوال.', 'Allow the app to use the microphone in your phone\'s settings.'));
      }
      _quiet = 0;
      _heard = false;
      _silentTicks = _ticks = 0;
      final path = p.join((await getTemporaryDirectory()).path, 'voice.wav');
      if (!mounted) return;
      await _recorder.start(
          const RecordConfig(
              encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1, noiseSuppress: true),
          path: path);
      _set(_State.listening);
      _levels = _recorder.onAmplitudeChanged(_tick).listen(_onLevel);
    } catch (e) {
      debugPrint('recording failed: $e');
      _set(_State.failed, tr('تعذر تشغيل الميكروفون.', 'Could not start the microphone.'));
    }
  }

  void _onLevel(Amplitude amplitude) {
    final db = amplitude.current.clamp(-60.0, 0.0);
    // أول قراءتين قبل أن يستقر الميكروفون.
    if (++_ticks <= 2) return;
    if (db < _quiet) _quiet = db;
    final speaking = db > _quiet + 12 && db > -45;
    if (speaking) _heard = true;
    _silentTicks = speaking ? 0 : _silentTicks + 1;
    if (mounted) setState(() => _level = (db + 60) / 60);
    // ثانية ونصف من الصمت بعد الكلام تنهي التسجيل.
    if ((_heard && _silentTicks >= 8) || _tick * _ticks >= _longest) _finish();
  }

  Future<void> _finish() async {
    if (_state != _State.listening) return;
    _set(_State.thinking);
    await _levels?.cancel();
    final path = await _recorder.stop();
    if (path == null) return _set(_State.failed, tr('تعذر حفظ التسجيل. حاول مرة أخرى.', 'Could not save the recording. Try again.'));
    try {
      if (!mounted) return;
      // المحرك يخترع كلامًا إذا كان التسجيل صامتًا.
      if (!_heard && _quiet < -45 && _level < 0.25) {
        return _set(_State.failed, tr('لم أسمع كلامًا واضحًا. حاول مرة أخرى.', 'I did not hear clear speech. Try again.'));
      }
      final products = await db.watchProducts(country.currency).first;
      final stores = await db.allStores();
      final watch = Stopwatch()..start();
      final result = await const Whisper(model: WhisperModel.base).transcribe(
        modelPath: voiceAddon.file.path,
        transcribeRequest: TranscribeRequest(
          audio: path,
          language: languageCode,
          threads: 4,
          isNoTimestamps: true,
          suppressNonSpeechTokens: true,
          initialPrompt: speechPrompt([for (final x in products) x.product.name],
              [for (final s in stores) s.name], country.spokenCurrency),
        ),
      );
      debugPrint('speech read in ${watch.elapsedMilliseconds}ms');
      final text = result.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (!mounted) return;
      if (normalizeArabic(text).length < 2) {
        return _set(_State.failed, tr('لم أسمع كلامًا واضحًا. حاول مرة أخرى.', 'I did not hear clear speech. Try again.'));
      }
      Navigator.pop(context, text);
    } catch (e) {
      debugPrint('speech failed: $e');
      _set(_State.failed, tr('تعذر تحليل الصوت. حاول مرة أخرى.', 'Could not analyse the recording. Try again.'));
    } finally {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final listening = _state == _State.listening;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(listening ? Icons.mic : Icons.mic_none,
              size: 64, color: listening ? const Color(0xFFB3261E) : null),
          const SizedBox(height: 16),
          Text(
            switch (_state) {
              _State.starting => tr('لحظة…', 'One moment…'),
              _State.listening => tr('تكلم الآن', 'Speak now'),
              _State.thinking => tr('جارٍ فهم كلامك…', 'Understanding what you said…'),
              _State.failed => _message,
            },
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          if (listening) ...[
            LinearProgressIndicator(value: _level),
            const SizedBox(height: 8),
            Text(tr('مثال: ${widget.example}', 'Example: ${widget.example}'), textAlign: TextAlign.center),
          ],
          if (_state == _State.thinking) const LinearProgressIndicator(),
          const SizedBox(height: 16),
          switch (_state) {
            _State.listening => FilledButton(onPressed: _finish, child: Text(tr('تم', 'Done'))),
            _State.failed => FilledButton(onPressed: _start, child: Text(tr('حاول', 'Try again'))),
            _ => const SizedBox(height: 40),
          },
        ],
      ),
    );
  }
}
