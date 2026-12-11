import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'icon_concepts.dart';

void main() {
  test('render icon concept PNGs', () async {
    final dir = Directory('build/brand')..createSync(recursive: true);
    final concepts = <String, void Function(ui.Canvas)>{
      'concept_a': paintConceptA,
      'concept_b': paintConceptB,
      'concept_c': paintConceptC,
    };

    for (final entry in concepts.entries) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      entry.value(canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(512, 512);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${dir.path}/${entry.key}.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }
  });
}
