import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Resamples the approved raster icon masters (02 APP ICON, from the AI
/// brand sheet) into every launcher icon. The vector painter was
/// superseded by the raster identity, so this tool only resizes — it never
/// repaints.
///
/// Run: flutter test tool/brand/render_app_icons_test.dart
Future<Uint8List> _bytes(String src, int size) async {
  final data = await File(src).readAsBytes();
  final codec = await ui.instantiateImageCodec(data);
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

Future<void> _write(String src, String dst, int px) async {
  final file = File(dst);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(await _bytes(src, px));
}

void main() {
  test('resample app icons from the approved raster masters', () async {
    const fullBleed = 'assets/brand/app_icon_1024.png';
    const foreground = 'assets/brand/app_icon_fg_1024.png';
    const monochrome = 'assets/brand/app_icon_mono_1024.png';

    // Store master and iOS 1024: full-bleed squircle.
    await _write(fullBleed, 'assets/brand/icon_1024.png', 1024);

    // Adaptive layers: content inside the centre 66%.
    await _write(foreground, 'assets/brand/adaptive_foreground_432.png', 432);
    await _write(monochrome, 'assets/brand/adaptive_monochrome_432.png', 432);

    // Android legacy square icon: full-bleed squircle, no outer frame.
    const legacy = <String, int>{
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final entry in legacy.entries) {
      await _write(
        fullBleed,
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
      );
    }

    // Android adaptive foreground and monochrome, 108dp at each density.
    const adaptive = <String, int>{
      'mdpi': 108,
      'hdpi': 162,
      'xhdpi': 216,
      'xxhdpi': 324,
      'xxxhdpi': 432,
    };
    for (final entry in adaptive.entries) {
      await _write(
        foreground,
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher_foreground.png',
        entry.value,
      );
      await _write(
        monochrome,
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher_monochrome.png',
        entry.value,
      );
    }

    // iOS app icon set.
    const ios = <String, int>{
      'Icon-App-20x20@1x.png': 20,
      'Icon-App-20x20@2x.png': 40,
      'Icon-App-20x20@3x.png': 60,
      'Icon-App-29x29@1x.png': 29,
      'Icon-App-29x29@2x.png': 58,
      'Icon-App-29x29@3x.png': 87,
      'Icon-App-40x40@1x.png': 40,
      'Icon-App-40x40@2x.png': 80,
      'Icon-App-40x40@3x.png': 120,
      'Icon-App-60x60@2x.png': 120,
      'Icon-App-60x60@3x.png': 180,
      'Icon-App-76x76@1x.png': 76,
      'Icon-App-76x76@2x.png': 152,
      'Icon-App-83.5x83.5@2x.png': 167,
      'Icon-App-1024x1024@1x.png': 1024,
    };
    for (final entry in ios.entries) {
      await _write(
        fullBleed,
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/${entry.key}',
        entry.value,
      );
    }
  });
}
