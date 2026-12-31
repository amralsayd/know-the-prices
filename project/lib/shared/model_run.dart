import 'dart:typed_data';

/// ناتج نموذج: القيم والأبعاد.
typedef ModelOutput = (Float32List, List<int>);
typedef ModelRun = Future<ModelOutput> Function(Float32List input, List<int> shape);
