import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/brand/qaada_logo.dart';

Future<void> _writePng(
  String path,
  int size,
  void Function(Canvas canvas, double size) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paint(canvas, size.toDouble());
  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
}

void main() {
  test('renders Qaada logo and launcher icon assets', () async {
    await _writePng('assets/brand/icon_1024.png', 1024, (canvas, size) {
      const QaadaLogoPainter(variant: QaadaLogoVariant.icon)
          .paint(canvas, Size.square(size));
    });
    await _writePng('assets/icon/icon.png', 1024, (canvas, size) {
      const QaadaLogoPainter(variant: QaadaLogoVariant.icon)
          .paint(canvas, Size.square(size));
    });

    // Android adaptive foreground: keep the badge inside the safe zone.
    await _writePng('assets/brand/adaptive_foreground_432.png', 432, (
      canvas,
      size,
    ) {
      canvas.translate(size * 0.16, size * 0.16);
      const QaadaLogoPainter().paint(canvas, Size.square(size * 0.68));
    });
    await _writePng('assets/brand/adaptive_monochrome_432.png', 432, (
      canvas,
      size,
    ) {
      canvas.translate(size * 0.16, size * 0.16);
      const QaadaLogoPainter(variant: QaadaLogoVariant.monochrome)
          .paint(canvas, Size.square(size * 0.68));
    });
  });
}
