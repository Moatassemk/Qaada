import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The 2026 brand marks are approved raster art kept as PNG masters under
/// `assets/brand/` (02 APP ICON and 03 BADGE from the AI sheet).
///
/// This tool resamples those masters into the icon files the app and the
/// build use. It never repaints the marks: the vector [QaadaLogoPainter]
/// was superseded by the raster identity.
///
/// Run: flutter test tool/brand/render_logo_test.dart
Future<Uint8List> _resampleBytes(String src, int size) async {
  final bytes = await File(src).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  if (image.width == size && image.height == size) {
    final out = await image.toByteData(format: ui.ImageByteFormat.png);
    return out!.buffer.asUint8List();
  }
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
    recorder,
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
  );
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    Paint()..filterQuality = ui.FilterQuality.high,
  );
  final out = await recorder.endRecording().toImage(size, size);
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  out.dispose();
  return png!.buffer.asUint8List();
}

Future<void> _resample(String src, String dst, int size) async {
  final file = File(dst);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(await _resampleBytes(src, size));
}

void main() {
  test('resamples the approved raster brand masters into icon files',
      () async {
    // Full-bleed launcher / store master (02 APP ICON).
    const master = 'assets/brand/app_icon_1024.png';
    await _resample(master, 'assets/brand/icon_1024.png', 1024);
    await _resample(master, 'assets/icon/icon.png', 1024);

    // Adaptive layers: content-only foreground kept inside the centre 66%.
    const foreground = 'assets/brand/app_icon_fg_1024.png';
    await _resample(foreground, 'assets/brand/adaptive_foreground_432.png', 432);

    // Monochrome (themed-icon) layer: white chechia + jasmine silhouette.
    const mono = 'assets/brand/app_icon_mono_1024.png';
    await _resample(mono, 'assets/brand/adaptive_monochrome_432.png', 432);
  });
}
