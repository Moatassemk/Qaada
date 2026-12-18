import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/app_colors.dart';
import 'package:qaada/design/brand/qaada_logo.dart';

/// Renders every launcher icon from the one vector source.
///
/// Run: flutter test tool/brand/render_app_icons_test.dart
void main() {
  test('render app icons', () async {
    Directory('assets/brand').createSync(recursive: true);

    // Store master and iOS 1024: full-bleed blue rounded-square icon.
    await _render(
      'assets/brand/icon_1024.png',
      1024,
      background: false,
      diameter: 1,
      launcher: true,
    );

    // Adaptive layers: 108dp canvas, mark inside the centre 66%.
    await _render(
      'assets/brand/adaptive_foreground_432.png',
      432,
      background: false,
      diameter: 0.61,
    );
    await _render(
      'assets/brand/adaptive_monochrome_432.png',
      432,
      background: false,
      diameter: 0.61,
      monochrome: true,
    );

    // Android legacy square icon: blue icon composition, no outer gold frame.
    const legacy = <String, int>{
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final entry in legacy.entries) {
      await _render(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
        background: false,
        diameter: 1,
        launcher: true,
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
      await _render(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher_foreground.png',
        entry.value,
        background: false,
        diameter: 0.61,
      );
      await _render(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher_monochrome.png',
        entry.value,
        background: false,
        diameter: 0.61,
        monochrome: true,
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
      await _render(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/${entry.key}',
        entry.value,
        background: false,
        diameter: 1,
        launcher: true,
      );
    }
  });
}

Future<void> _render(
  String path,
  int px, {
  required bool background,
  required double diameter,
  bool monochrome = false,
  bool launcher = false,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final side = px.toDouble();

  if (background) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, side, side),
      Paint()..color = AppColors.accentGold,
    );
  }

  if (launcher) {
    const QaadaLogoPainter(variant: QaadaLogoVariant.icon)
        .paint(canvas, Size.square(side));
  } else {
    canvas.save();
    final inset = side * (1 - diameter) / 2;
    canvas.translate(inset, inset);
    QaadaLogoPainter(
      variant: monochrome ? QaadaLogoVariant.monochrome : QaadaLogoVariant.badge,
    ).paint(canvas, Size.square(side * diameter));
    canvas.restore();
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(px, px);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
  picture.dispose();
}
