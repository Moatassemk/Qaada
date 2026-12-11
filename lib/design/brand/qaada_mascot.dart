import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app_colors.dart';

/// «فنّوش», the Qaada mascot: a fennec head with very large ears.
///
/// It appears only on the home screen, the win screen and empty states.
/// Drawn with flat shapes so it stays sharp at any size and costs no asset
/// bytes. The palette is the brand palette plus one fur tone.
enum MascotPose { neutral, cheering, shh }

class QaadaMascot extends StatelessWidget {
  const QaadaMascot({
    super.key,
    this.size = 160,
    this.pose = MascotPose.neutral,
  });

  final double size;
  final MascotPose pose;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(painter: QaadaMascotPainter(pose)),
        ),
      );
}

/// Fur tones. Deliberately warmer and lighter than [AppColors.goldDeep] so the
/// face reads as a character and not as a gold badge.
const Color _fur = Color(0xFFE4A24A);
const Color _furDeep = Color(0xFFC8812B);
const Color _cream = Color(0xFFFFF1D9);

class QaadaMascotPainter extends CustomPainter {
  const QaadaMascotPainter(this.pose);

  final MascotPose pose;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240, size.height / 240);

    _ears(canvas);
    _head(canvas);
    _face(canvas);
    if (pose == MascotPose.cheering) _sparkles(canvas);
    if (pose == MascotPose.shh) _paw(canvas);

    canvas.restore();
  }

  // ── Ears ──────────────────────────────────────────────────────────
  void _ears(Canvas canvas) {
    final outer = Paint()..color = _fur;
    final inner = Paint()..color = _cream;

    final left = Path()
      ..moveTo(66, 132)
      ..quadraticBezierTo(36, 74, 32, 16)
      ..quadraticBezierTo(80, 46, 124, 90)
      ..close();
    final right = Path()
      ..moveTo(174, 132)
      ..quadraticBezierTo(204, 74, 208, 16)
      ..quadraticBezierTo(160, 46, 116, 90)
      ..close();

    canvas.drawPath(left, outer);
    canvas.drawPath(right, outer);

    final leftIn = Path()
      ..moveTo(84, 112)
      ..quadraticBezierTo(60, 72, 56, 40)
      ..quadraticBezierTo(86, 60, 110, 88)
      ..close();
    final rightIn = Path()
      ..moveTo(156, 112)
      ..quadraticBezierTo(180, 72, 184, 40)
      ..quadraticBezierTo(154, 60, 130, 88)
      ..close();
    canvas.drawPath(leftIn, inner);
    canvas.drawPath(rightIn, inner);
  }

  // ── Head ──────────────────────────────────────────────────────────
  void _head(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTRB(58, 86, 182, 198),
      Paint()..color = _fur,
    );
    // Muzzle.
    canvas.drawOval(
      const Rect.fromLTRB(82, 142, 158, 202),
      Paint()..color = _cream,
    );
  }

  // ── Face ──────────────────────────────────────────────────────────
  void _face(Canvas canvas) {
    final ink = Paint()..color = AppColors.onSurface;

    // Nose.
    final nose = Path()
      ..moveTo(111, 157)
      ..quadraticBezierTo(120, 153, 129, 157)
      ..quadraticBezierTo(124, 167, 120, 167)
      ..quadraticBezierTo(116, 167, 111, 157)
      ..close();
    canvas.drawPath(nose, ink);

    switch (pose) {
      case MascotPose.neutral:
        _openEye(canvas, const Offset(94, 130));
        _openEye(canvas, const Offset(146, 130));
        _smile(canvas);
      case MascotPose.cheering:
        _happyEye(canvas, const Offset(94, 132));
        _happyEye(canvas, const Offset(146, 132));
        canvas.drawOval(
          const Rect.fromLTRB(106, 168, 134, 190),
          ink,
        );
        canvas.drawOval(
          const Rect.fromLTRB(113, 178, 127, 188),
          Paint()..color = const Color(0xFFE9736C),
        );
      case MascotPose.shh:
        _slyEye(canvas, const Offset(94, 134));
        _slyEye(canvas, const Offset(146, 134));
    }
  }

  void _openEye(Canvas canvas, Offset centre) {
    canvas.drawCircle(centre, 11, Paint()..color = AppColors.onSurface);
    canvas.drawCircle(
      centre.translate(3, -3),
      4,
      Paint()..color = _cream,
    );
  }

  void _happyEye(Canvas canvas, Offset centre) {
    final paint = Paint()
      ..color = AppColors.onSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(centre.dx - 12, centre.dy + 4)
      ..quadraticBezierTo(
          centre.dx, centre.dy - 12, centre.dx + 12, centre.dy + 4);
    canvas.drawPath(path, paint);
  }

  void _slyEye(Canvas canvas, Offset centre) {
    final paint = Paint()
      ..color = AppColors.onSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(centre.dx - 12, centre.dy)
      ..quadraticBezierTo(centre.dx, centre.dy + 10, centre.dx + 12, centre.dy);
    canvas.drawPath(path, paint);
  }

  void _smile(Canvas canvas) {
    final stroke = Paint()
      ..color = AppColors.onSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(112, 176)
        ..quadraticBezierTo(120, 184, 128, 176),
      stroke,
    );
  }

  // ── Paw over the mouth ────────────────────────────────────────────
  void _paw(Canvas canvas) {
    final fur = Paint()..color = _fur;
    final crease = Paint()
      ..color = _furDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // Palm.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(97, 200, 153, 228),
        const Radius.circular(13),
      ),
      fur,
    );
    // Knuckles.
    for (final x in [109.0, 125.0, 141.0]) {
      canvas.drawCircle(Offset(x, 200), 10, fur);
    }
    // Raised index finger over the lips.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(114, 168, 132, 210),
        const Radius.circular(9),
      ),
      fur,
    );
    // Two creases between the knuckles.
    canvas.drawLine(const Offset(117, 204), const Offset(117, 216), crease);
    canvas.drawLine(const Offset(133, 204), const Offset(133, 216), crease);
  }

  // ── Sparkles ──────────────────────────────────────────────────────
  void _sparkles(Canvas canvas) {
    final paint = Paint()..color = AppColors.accentGold;
    for (final (x, y, r) in const [
      (30.0, 74.0, 9.0),
      (212.0, 52.0, 11.0),
      (222.0, 116.0, 6.0),
      (22.0, 140.0, 5.0),
    ]) {
      canvas.drawPath(_star(Offset(x, y), r), paint);
    }
  }

  Path _star(Offset centre, double r) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? r : r * 0.32;
      final angle = -math.pi / 2 + i * math.pi / 4;
      final x = centre.dx + radius * math.cos(angle);
      final y = centre.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(QaadaMascotPainter old) => old.pose != pose;
}
