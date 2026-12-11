import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

class ZellijPattern extends StatelessWidget {
  const ZellijPattern({
    super.key,
    this.primaryColor = AppColors.onPrimary,
    this.secondaryColor = AppColors.accentGold,
    this.opacity = 0.05,
    this.tileSize = 88,
    this.lineWidth = 1.2,
  });

  final Color primaryColor;
  final Color secondaryColor;
  final double opacity;
  final double tileSize;
  final double lineWidth;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: IgnorePointer(
          child: CustomPaint(
            painter: _ZellijPainter(
              primaryColor: primaryColor,
              secondaryColor: secondaryColor,
              opacity: opacity,
              tileSize: tileSize,
              lineWidth: lineWidth,
            ),
          ),
        ),
      ),
    );
  }
}

class _ZellijPainter extends CustomPainter {
  _ZellijPainter({
    required this.primaryColor,
    required this.secondaryColor,
    required this.opacity,
    required this.tileSize,
    required this.lineWidth,
  });

  final Color primaryColor;
  final Color secondaryColor;
  final double opacity;
  final double tileSize;
  final double lineWidth;

  static final Map<(Color, Color, double, double, double), ui.Picture> _tiles =
      {};

  ui.Picture _buildTile() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final primary = Paint()
      ..color = primaryColor.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth;
    final secondary = Paint()
      ..color = secondaryColor.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth;
    final center = tileSize / 2;
    final outerRadius = tileSize * 0.42;
    final innerRadius = tileSize * 0.19;
    final star = Path();
    for (var point = 0; point < 16; point++) {
      final radius = point.isEven ? outerRadius : innerRadius;
      final angle = -math.pi / 2 + point * math.pi / 8;
      final offset = Offset(
        center + math.cos(angle) * radius,
        center + math.sin(angle) * radius,
      );
      if (point == 0) {
        star.moveTo(offset.dx, offset.dy);
      } else {
        star.lineTo(offset.dx, offset.dy);
      }
    }
    star.close();
    canvas.drawPath(star, primary);

    final innerStar = Path();
    for (var point = 0; point < 16; point++) {
      final radius = point.isEven ? innerRadius : innerRadius * 0.48;
      final angle = -math.pi / 2 + point * math.pi / 8;
      final offset = Offset(
        center + math.cos(angle) * radius,
        center + math.sin(angle) * radius,
      );
      if (point == 0) {
        innerStar.moveTo(offset.dx, offset.dy);
      } else {
        innerStar.lineTo(offset.dx, offset.dy);
      }
    }
    innerStar.close();
    canvas.drawPath(innerStar, secondary);
    canvas.drawCircle(Offset(center, center), lineWidth, secondary);

    return recorder.endRecording();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final key = (
      primaryColor,
      secondaryColor,
      opacity,
      tileSize,
      lineWidth,
    );
    final tile = _tiles.putIfAbsent(key, _buildTile);
    for (var y = -tileSize; y < size.height + tileSize; y += tileSize) {
      for (var x = -tileSize; x < size.width + tileSize; x += tileSize) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawPicture(tile);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ZellijPainter oldDelegate) =>
      oldDelegate.primaryColor != primaryColor ||
      oldDelegate.secondaryColor != secondaryColor ||
      oldDelegate.opacity != opacity ||
      oldDelegate.tileSize != tileSize ||
      oldDelegate.lineWidth != lineWidth;
}
