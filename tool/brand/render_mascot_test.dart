import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/app_colors.dart';
import 'package:qaada/design/brand/qaada_mascot.dart';

void main() {
  test('render mascot poses', () async {
    Directory('build/brand').createSync(recursive: true);
    const poses = [
      MascotPose.neutral,
      MascotPose.cheering,
      MascotPose.shh,
    ];

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Light band.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1260, 480),
      Paint()..color = AppColors.surface,
    );
    for (var i = 0; i < poses.length; i++) {
      _draw(canvas, poses[i], Offset(20 + i * 420, 40), 400);
    }

    // Dark band.
    canvas.drawRect(
      const Rect.fromLTWH(0, 480, 1260, 480),
      Paint()..color = AppColors.primaryDeep,
    );
    for (var i = 0; i < poses.length; i++) {
      _draw(canvas, poses[i], Offset(20 + i * 420, 520), 400);
    }

    // Small band.
    canvas.drawRect(
      const Rect.fromLTWH(0, 960, 1260, 160),
      Paint()..color = AppColors.surfaceRaised,
    );
    for (var i = 0; i < poses.length; i++) {
      _draw(canvas, poses[i], Offset(30 + i * 130, 980), 96);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(1260, 1120);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/brand/mascot_poses.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
    picture.dispose();
  });
}

void _draw(Canvas canvas, MascotPose pose, Offset at, double size) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  QaadaMascotPainter(pose).paint(canvas, Size(size, size));
  canvas.restore();
}
