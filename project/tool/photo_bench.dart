// قياس البحث بالصورة: مجلد فيه <رقم>_0.jpg للمحفوظ و<رقم>_1.jpg لصورة أخرى للمنتج نفسه.
import 'dart:io';
import 'dart:typed_data';

import 'package:know_the_prices/features/photo_search/photo_matcher.dart';

Future<void> main(List<String> args) async {
  final client = HttpClient();
  Future<(Float32List, List<int>)> model(Float32List input, List<int> shape) async {
    final request = await client.postUrl(Uri.parse('http://${args[0]}:8000/dino'));
    request.headers.set('x-shape', shape.join(','));
    final body = input.buffer.asUint8List();
    request.contentLength = body.length;
    request.add(body);
    final response = await request.close();
    final bytes = BytesBuilder();
    await response.forEach(bytes.add);
    return (
      Uint8List.fromList(bytes.takeBytes()).buffer.asFloat32List(),
      response.headers.value('x-shape')!.split(',').map(int.parse).toList()
    );
  }

  final photos = <String, int>{}, vectors = <String, Uint8List>{}, queries = <int, Float32List>{};
  for (final f in Directory(args[1]).listSync().whereType<File>()) {
    final [id, kind] = f.uri.pathSegments.last.split('.').first.split('_');
    final vector = await photoVector(model, f.readAsBytesSync());
    if (kind == '0') {
      photos[id] = int.parse(id);
      vectors[id] = vectorToBytes(vector);
    } else {
      queries[int.parse(id)] = vector;
    }
  }
  var first = 0, third = 0;
  for (final MapEntry(key: id, value: vector) in queries.entries) {
    final ranked = rankProducts(vector, photos, vectors, const {});
    if (ranked.first == id) first++;
    if (ranked.take(3).contains(id)) third++;
  }
  stdout.writeln('saved ${photos.length}, first $first/${queries.length}, top three $third/${queries.length}');
  client.close();
}
