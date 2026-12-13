import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The red and blue block ribbon from the mock's edges.
class QaadaBand extends StatelessWidget {
  const QaadaBand({
    super.key,
    this.height = 14,
    this.blockWidth = 22,
    this.gap = 7,
    this.background = AppColors.surface,
  });

  final double height;
  final double blockWidth;
  final double gap;
  final Color background;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _BandPainter(
              blockWidth: blockWidth,
              gap: gap,
              background: background,
            ),
          ),
        ),
      );
}

class _BandPainter extends CustomPainter {
  const _BandPainter({
    required this.blockWidth,
    required this.gap,
    required this.background,
  });

  final double blockWidth;
  final double gap;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final blockHeight = size.height * 0.58;
    final top = (size.height - blockHeight) / 2;
    final step = blockWidth + gap;
    var index = 0;
    for (var x = gap / 2; x < size.width; x += step) {
      final color = index.isEven ? AppColors.primary : AppColors.danger;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, blockWidth, blockHeight),
          const Radius.circular(3),
        ),
        Paint()..color = color,
      );
      index++;
    }
  }

  @override
  bool shouldRepaint(_BandPainter oldDelegate) =>
      oldDelegate.blockWidth != blockWidth ||
      oldDelegate.gap != gap ||
      oldDelegate.background != background;
}

/// A thin gold rule with an eight-point star in the middle.
class StarDivider extends StatelessWidget {
  const StarDivider({
    super.key,
    this.width = 168,
    this.color = AppColors.accentGold,
    this.lineColor,
  });

  final double width;
  final Color color;
  final Color? lineColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 18,
      child: CustomPaint(
        painter: _StarDividerPainter(
          color: color,
          lineColor: lineColor ?? color.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}

class _StarDividerPainter extends CustomPainter {
  const _StarDividerPainter({required this.color, required this.lineColor});

  final Color color;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(middle - 16, size.height / 2),
      line,
    );
    canvas.drawLine(
      Offset(middle + 16, size.height / 2),
      Offset(size.width, size.height / 2),
      line,
    );
    final r = size.height * 0.42;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final radius = i.isEven ? r : r * 0.44;
      final angle = -math.pi / 2 + i * math.pi / 8;
      final point = Offset(
        middle + radius * math.cos(angle),
        size.height / 2 + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarDividerPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.lineColor != lineColor;
}
