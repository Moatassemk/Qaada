import 'dart:math';

import 'package:flutter/material.dart';

/// نقش زليج تونسي خفيف: شبكة قطريّة ونجوم ثمانية.
class ZellijPattern extends StatelessWidget {
  const ZellijPattern({
    super.key,
    this.color = Colors.white,
    this.opacity = 0.05,
  });

  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ZellijPainter(color.withValues(alpha: opacity)),
      ),
    );
  }
}

class _ZellijPainter extends CustomPainter {
  _ZellijPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    const step = 64.0;
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), paint);
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }

    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        canvas.save();
        canvas.translate(x, y);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: 13, height: 13),
          paint,
        );
        canvas.rotate(pi / 4);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: 13, height: 13),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ZellijPainter oldDelegate) => oldDelegate.color != color;
}
