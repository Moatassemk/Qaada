import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../design/app_colors.dart';

/// سياق القوس التونسي (Tunisian Arch) المعتمد في الهوية البصرية لقعدة.
class QaadaArch extends StatelessWidget {
  const QaadaArch({
    super.key,
    required this.child,
    this.height = 140,
    this.showStar = true,
  });

  final Widget child;
  final double height;
  final bool showStar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(double.infinity, height),
            painter: QaadaArchPainter(showStar: showStar),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Center(child: child),
            ),
          ),
        ],
      ),
    );
  }
}

class QaadaArchPainter extends CustomPainter {
  const QaadaArchPainter({this.showStar = true});
  final bool showStar;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(16, 8, size.width - 32, size.height - 8);
    final archPath = _archPath(rect);

    // Blue background of the arch
    canvas.drawPath(archPath, Paint()..color = AppColors.primary);

    // Inner cream/surface recess
    final inner = _archPath(rect.deflate(6));
    canvas.drawPath(inner, Paint()..color = AppColors.surfaceRaised);

    // Gold bead ring
    final paintGold = Paint()..color = AppColors.accentGold;
    for (final metric in _archPath(rect.deflate(3)).computeMetrics()) {
      for (var d = 10.0; d < metric.length; d += 22) {
        final t = metric.getTangentForOffset(d);
        if (t != null) canvas.drawCircle(t.position, 3, paintGold);
      }
    }

    if (showStar) {
      // Saffron khatam star above the arch apex
      final starCenter = Offset(size.width / 2, 4);
      canvas.drawPath(_khatam(starCenter, 18, 12), paintGold);
      canvas.drawCircle(starCenter, 4, Paint()..color = AppColors.primaryDeep);
    }
  }

  Path _archPath(Rect rect) {
    final radius = rect.width / 2;
    return Path()
      ..moveTo(rect.left, rect.bottom - 16)
      ..lineTo(rect.left, rect.top + radius)
      ..arcToPoint(
        Offset(rect.right, rect.top + radius),
        radius: Radius.elliptical(radius, radius * 0.9),
        clockwise: true,
      )
      ..lineTo(rect.right, rect.bottom - 16)
      ..quadraticBezierTo(rect.right, rect.bottom, rect.right - 16, rect.bottom)
      ..lineTo(rect.left + 16, rect.bottom)
      ..quadraticBezierTo(rect.left, rect.bottom, rect.left, rect.bottom - 16)
      ..close();
  }

  Path _khatam(Offset centre, double outer, double inner) {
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
  bool shouldRepaint(QaadaArchPainter oldDelegate) => oldDelegate.showStar != showStar;
}
