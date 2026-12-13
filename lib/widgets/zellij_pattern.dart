import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The eight-point star field from the new direction.
///
/// One tile holds a star and a small diamond. The picture is cached, so a
/// full-screen field costs one draw call per tile and repaints nothing.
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

  static final Map<(Color, Color, double, double), ui.Picture> _tiles = {};

  ui.Picture _buildTile() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final starPaint = Paint()
      ..color = primaryColor.withValues(alpha: opacity)
      ..isAntiAlias = true;
    final diamondPaint = Paint()
      ..color = secondaryColor.withValues(alpha: opacity * 0.9)
      ..isAntiAlias = true;

    final centre = Offset(tileSize / 2, tileSize / 2);
    canvas.drawPath(
      _star(centre, tileSize * 0.36, tileSize * 0.15),
      starPaint,
    );

    // A small rotated square in the gap between four stars.
    final dot = tileSize * 0.075;
    final diamond = Path()
      ..moveTo(0, -dot)
      ..lineTo(dot, 0)
      ..lineTo(0, dot)
      ..lineTo(-dot, 0)
      ..close();
    canvas
      ..save()
      ..translate(tileSize * 0.02, tileSize * 0.02)
      ..drawPath(diamond, diamondPaint)
      ..restore();

    return recorder.endRecording();
  }

  Path _star(Offset centre, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 8;
      final point = Offset(
        centre.dx + radius * math.cos(angle),
        centre.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final key = (primaryColor, secondaryColor, opacity, tileSize);
    final tile = _tiles.putIfAbsent(key, _buildTile);
    for (var y = -tileSize; y < size.height + tileSize; y += tileSize) {
      for (var x = -tileSize; x < size.width + tileSize; x += tileSize) {
        canvas
          ..save()
          ..translate(x, y)
          ..drawPicture(tile)
          ..restore();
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
