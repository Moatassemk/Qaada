import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/app_colors.dart';
import 'package:qaada/design/brand/qaada_wordmark.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final bytes = await File('assets/fonts/Lalezar-Regular.ttf').readAsBytes();
    final loader = FontLoader('Lalezar')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
  });

  test('render wordmark ladder', () async {
    Directory('build/brand').createSync(recursive: true);

    await _ladder(
      'build/brand/word_light.png',
      background: AppColors.surface,
      color: AppColors.onSurface,
    );
    await _ladder(
      'build/brand/word_dark.png',
      background: AppColors.primaryDeep,
      color: AppColors.surface,
    );
  });
}

Future<void> _ladder(
  String path, {
  required Color background,
  required Color color,
}) async {
  const w = 900;
  const h = 560;
  const heights = <double>[200, 96, 56, 28];
  const tops = <double>[20, 250, 370, 450];

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 900, 560),
    Paint()..color = background,
  );

  for (var i = 0; i < heights.length; i++) {
    canvas.save();
    canvas.translate(40, tops[i]);
    QaadaWordmarkPainter(
      height: heights[i],
      color: color,
      accentColor: AppColors.accentGold,
    ).paint(canvas, Size(w - 80, heights[i]));
    canvas.restore();
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
  picture.dispose();
}
