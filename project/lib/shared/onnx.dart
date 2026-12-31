import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import 'model_run.dart';

Future<ModelRun> loadModel(String asset) async =>
    _runner(await OnnxRuntime().createSessionFromAsset(asset));

Future<ModelRun> loadModelFile(String path) async =>
    _runner(await OnnxRuntime().createSession(path));

ModelRun _runner(OrtSession session) => (input, shape) async {
      final x = await OrtValue.fromList(input, shape);
      try {
        final output = (await session.run({session.inputNames.single: x})).values.single;
        final list = await output.asFlattenedList();
        final data = list is Float32List ? list : Float32List(list.length);
        if (list is! Float32List) {
          for (var i = 0; i < data.length; i++) {
            data[i] = (list[i] as num).toDouble();
          }
        }
        final result = (data, List<int>.of(output.shape));
        await output.dispose();
        return result;
      } finally {
        await x.dispose();
      }
    };
