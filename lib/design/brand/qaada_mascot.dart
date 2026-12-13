import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app_colors.dart';

/// «الشاشية», the Qaada mascot: a smiling red chechia with a navy tassel.
///
/// It appears on the home hero and the win screen. Flat shapes only, so it
/// stays sharp at any size and costs no asset bytes.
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

const Color _chechia = AppColors.danger;
const Color _chechiaDeep = Color(0xFF962513);
const Color _chechiaLight = Color(0xFFD9563C);
const Color _blush = Color(0xFFF08E7E);
const Color _cream = Color(0xFFFFF1D9);

class QaadaMascotPainter extends CustomPainter {
  const QaadaMascotPainter(this.pose);

  final MascotPose pose;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240, size.height / 240);

    _shadow(canvas);
    _tassel(canvas);
    _body(canvas);
    _cuff(canvas);
    _highlight(canvas);
    _face(canvas);
    if (pose == MascotPose.cheering) _sparkles(canvas);
    if (pose == MascotPose.shh) _finger(canvas);

    canvas.restore();
  }

  // ── Ground shadow ─────────────────────────────────────────────────
  void _shadow(Canvas canvas) {
    canvas.drawOval(
      const Rect.fromLTRB(56, 212, 184, 230),
      Paint()..color = AppColors.primaryDeep.withValues(alpha: 0.12),
    );
  }

  // ── Tassel and cord ───────────────────────────────────────────────
  void _tassel(Canvas canvas) {
    final cord = Paint()
      ..color = AppColors.primaryDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(152, 62)
        ..cubicTo(202, 48, 218, 94, 206, 134),
      cord,
    );
    canvas.drawCircle(
      const Offset(152, 62),
      4.5,
      Paint()..color = AppColors.primaryDeep,
    );

    // Gold collar.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(197, 129, 215, 141),
        const Radius.circular(4),
      ),
      Paint()..color = AppColors.accentGold,
    );

    // Navy tassel skirt.
    canvas.drawPath(
      Path()
        ..moveTo(201, 139)
        ..lineTo(214, 144)
        ..lineTo(218, 188)
        ..quadraticBezierTo(208, 200, 198, 188)
        ..close(),
      Paint()..color = AppColors.primaryDeep,
    );
    final strand = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.65)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (final x in [203.0, 208.0, 213.0]) {
      canvas.drawLine(Offset(x, 156), Offset(x, 186), strand);
    }
  }

  // ── Body ──────────────────────────────────────────────────────────
  void _body(Canvas canvas) {
    final shape = Path()
      ..moveTo(62, 78)
      ..quadraticBezierTo(120, 64, 178, 78)
      ..lineTo(192, 186)
      ..quadraticBezierTo(196, 214, 162, 214)
      ..lineTo(78, 214)
      ..quadraticBezierTo(44, 214, 48, 186)
      ..close();
    canvas.drawPath(shape, Paint()..color = _chechia);
  }

  void _cuff(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(52, 46, 188, 88),
        const Radius.circular(20),
      ),
      Paint()..color = _chechiaDeep,
    );
    // A lighter rolled edge on top.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(62, 50, 178, 62),
        const Radius.circular(6),
      ),
      Paint()..color = _chechia.withValues(alpha: 0.55),
    );
  }

  void _highlight(Canvas canvas) {
    canvas.save();
    canvas.translate(76, 140);
    canvas.rotate(-0.05);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-6, -48, 7, 50),
        const Radius.circular(7),
      ),
      Paint()..color = _chechiaLight.withValues(alpha: 0.55),
    );
    canvas.restore();
  }

  // ── Face ──────────────────────────────────────────────────────────
  void _face(Canvas canvas) {
    final ink = Paint()..color = AppColors.primaryDeep;

    canvas.drawOval(
      const Rect.fromLTRB(54, 166, 78, 180),
      Paint()..color = _blush.withValues(alpha: 0.55),
    );
    canvas.drawOval(
      const Rect.fromLTRB(162, 166, 186, 180),
      Paint()..color = _blush.withValues(alpha: 0.55),
    );

    switch (pose) {
      case MascotPose.neutral:
        _openEye(canvas, const Offset(94, 140));
        _openEye(canvas, const Offset(146, 140));
        _smile(canvas);
      case MascotPose.cheering:
        _happyEye(canvas, const Offset(94, 142));
        _happyEye(canvas, const Offset(146, 142));
        canvas.drawOval(
          const Rect.fromLTRB(107, 172, 133, 194),
          ink,
        );
        canvas.drawOval(
          const Rect.fromLTRB(114, 184, 126, 194),
          Paint()..color = const Color(0xFFE9736C),
        );
      case MascotPose.shh:
        _openEye(canvas, const Offset(94, 140));
        _openEye(canvas, const Offset(146, 140));
    }
  }

  void _openEye(Canvas canvas, Offset centre) {
    canvas.drawOval(
      Rect.fromCenter(center: centre, width: 40, height: 44),
      Paint()..color = _cream,
    );
    canvas.drawCircle(
      centre.translate(2, 2),
      12,
      Paint()..color = AppColors.primaryDeep,
    );
    canvas.drawCircle(
      centre.translate(6, -2),
      4.5,
      Paint()..color = _cream,
    );
  }

  void _happyEye(Canvas canvas, Offset centre) {
    final paint = Paint()
      ..color = AppColors.primaryDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(centre.dx - 13, centre.dy + 4)
        ..quadraticBezierTo(
            centre.dx, centre.dy - 10, centre.dx + 13, centre.dy + 4),
      paint,
    );
  }

  void _smile(Canvas canvas) {
    final stroke = Paint()
      ..color = AppColors.primaryDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(108, 177)
        ..quadraticBezierTo(120, 188, 132, 177),
      stroke,
    );
  }

  /// A cream finger held over the lips for the hush pose.
  void _finger(Canvas canvas) {
    canvas.save();
    canvas.translate(120, 182);
    canvas.rotate(-0.10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-12, -42, 12, 24),
        const Radius.circular(12),
      ),
      Paint()..color = _cream,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-10, -38, -1, -12),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.65),
    );
    canvas.restore();
  }

  // ── Sparkles ──────────────────────────────────────────────────────
  void _sparkles(Canvas canvas) {
    final paint = Paint()..color = AppColors.accentGold;
    for (final (x, y, r) in const [
      (28.0, 80.0, 9.0),
      (214.0, 56.0, 11.0),
      (224.0, 122.0, 6.0),
      (20.0, 150.0, 5.0),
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
