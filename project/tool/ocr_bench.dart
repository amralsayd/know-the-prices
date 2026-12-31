// قياس قراءة صور test/fixtures/labels بكود التطبيق نفسه. طريقة التشغيل في README.
import 'dart:io';
import 'dart:typed_data';

import 'package:know_the_prices/features/shelf_label/label_parser.dart';
import 'package:know_the_prices/features/shelf_label/ocr_engine.dart';
import 'package:know_the_prices/shared/model_run.dart';

const expected = {
  'IMG_20261228_155323': 16.99,
  'IMG_20261228_155413': 2.5,
  'IMG_20261228_155437': 4.25,
  'IMG_20261228_155533': 359.0,
  'IMG_20261228_155556': 152.0,
  'IMG_20261228_155628': 31.99,
  'IMG_20261228_155656': 35.0,
  'IMG_20261228_155713': 11.99,
  'IMG_20261228_155813': 3.5,
  'IMG_20261228_155832': 39.99,
  'IMG_20261228_160028': 7.5,
  'IMG_20261228_160146': 39.99,
  'IMG_20261228_160202': 28.99,
  'IMG_20261228_160224': 51.99,
  'Screenshot_2026-12-29-12-25-59-51': 22.5,
};

Future<void> main(List<String> args) async {
  final client = HttpClient();
  ModelRun model(String name) => (input, shape) async {
        final request = await client.postUrl(Uri.parse('http://${args.first}:8000/$name'));
        request.headers.set('x-shape', shape.join(','));
        final body = input.buffer.asUint8List();
        request.contentLength = body.length;
        request.add(body);
        final response = await request.close();
        final bytes = BytesBuilder();
        await response.forEach(bytes.add);
        final data = Uint8List.fromList(bytes.takeBytes());
        return (
          data.buffer.asFloat32List(),
          response.headers.value('x-shape')!.split(',').map(int.parse).toList()
        );
      };
  final engine = OcrEngine(
    detect: model('det'),
    recognize: model('rec_ar'),
    characters: File('assets/ocr/rec_ar.txt').readAsStringSync().split('\n'),
  );
  var correct = 0;
  // صور إضافية بالصيغة path=price.
  final files = {
    for (final e in expected.entries) 'test/fixtures/labels/${e.key}.jpg': e.value,
    for (final a in args.skip(1))
      if (a.contains('=')) a.split('=').first: double.parse(a.split('=').last),
  };
  for (final MapEntry(key: path, value: price) in files.entries) {
    final watch = Stopwatch()..start();
    final file = File(path);
    final id = path.split('/').last;
    final bytes = file.readAsBytesSync();
    final info = await readLabel(engine, bytes, const []);
    final time = watch.elapsedMilliseconds;
    final ok = info.price == price;
    if (ok) correct++;
    stdout.writeln('${ok ? 'OK ' : 'BAD'} $id ${time}ms '
        'price=${info.price} (expected $price) name=${info.name} store=${info.store}');
    if (!ok || args.contains('-v')) {
      for (final l in await engine.read(bytes)) {
        stdout.writeln('      ${l.text} <${l.width.round()}x${l.height.round()}, ${l.score.toStringAsFixed(2)}>');
      }
    }
  }
  stdout.writeln('correct $correct/${files.length}');
  client.close();
}
