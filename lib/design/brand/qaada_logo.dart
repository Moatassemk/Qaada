import 'dart:math' as math;

import '../../flutter_material.dart';

import '../app_colors.dart';
import '../app_type.dart';
import 'interactive_qaada_chechia.dart';
import 'qaada_wordmark.dart';

/// Visual treatment for [QaadaLogoMark].
enum QaadaLogoVariant {
  /// Full-bleed launcher/store icon: chechia speech bubble on a night-blue
  /// zellige tile. No rounded corners or transparency.
  icon,

  /// Rounded app tile with shadow, used on splash, home and onboarding.
  badge,

  /// Transparent mark (chechia, speech tail, jasmine) for the Android adaptive
  /// foreground layer.
  foreground,

  /// One-colour white silhouette for Android themed/monochrome icons.
  monochrome,
}

/// The Qaada logo mark.
///
/// The red Tunisian chechia doubles as a speech bubble (a «قعدة» is a gathering
/// where people talk and play), with a cream speech tail, a jasmine blossom and
/// a saffron khatam star field on Sidi Bou Said blue. Designed as the app icon
/// first, so it stays crisp from launcher size to splash scale.
class QaadaLogoMark extends StatelessWidget {
  const QaadaLogoMark({
    super.key,
    this.size = 160,
    this.variant = QaadaLogoVariant.badge,
    this.blinkAmount = 0,
    this.eyeOffset = Offset.zero,
    this.tasselSway = 0,
    this.excitement = 0,
    this.shh = false,
    this.showFace = true,
  });

  final double size;
  final QaadaLogoVariant variant;

  /// 0 = eyes open, 1 = eyes fully closed.
  final double blinkAmount;

  /// Pupil offset in the painter's 512-unit coordinate space.
  final Offset eyeOffset;

  /// Tassel rotation in radians around its anchor.
  final double tasselSway;

  /// 0 = calm identity, 1 = full cheer face and sparkles.
  final double excitement;
  final bool shh;
  final bool showFace;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'شعار قعدة',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: QaadaLogoPainter(
            variant: variant,
            blinkAmount: blinkAmount,
            eyeOffset: eyeOffset,
            tasselSway: tasselSway,
            excitement: excitement,
            shh: shh,
            showFace: showFace,
          ),
        ),
      ),
    );
  }
}

/// Paints the Qaada mark. This is the vector source of truth for the splash,
/// the home lockup and every generated launcher/store icon; see
/// `tool/brand/render_logo_test.dart` and `tool/brand/render_app_icons_test.dart`.
class QaadaLogoPainter extends CustomPainter {
  const QaadaLogoPainter({
    this.variant = QaadaLogoVariant.badge,
    this.blinkAmount = 0,
    this.eyeOffset = Offset.zero,
    this.tasselSway = 0,
    this.excitement = 0,
    this.shh = false,
    this.showFace = true,
  });

  final QaadaLogoVariant variant;
  final double blinkAmount;
  final Offset eyeOffset;
  final double tasselSway;
  final double excitement;
  final bool shh;
  final bool showFace;

  static const Color _red = Color(0xFFD32F2F);
  static const Color _redDeep = Color(0xFF9A1B1B);
  static const Color _blue = Color(0xFF1B4DB1);
  static const Color _blueDeep = Color(0xFF0C2461);
  static const Color _blueNight = Color(0xFF071A45);
  static const Color _cream = Color(0xFFFFF6E3);
  static const Color _creamShade = Color(0xFFE8D5AE);
  static const Color _ink = Color(0xFF0C2461);
  static const Color _leaf = Color(0xFF2E7D3A);
  static const Color _leafDeep = Color(0xFF1D5B2A);
  static const Color _pink = Color(0xFFF78E8E);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 512, size.height / 512);

    switch (variant) {
      case QaadaLogoVariant.monochrome:
        _paintMonochrome(canvas);
      case QaadaLogoVariant.foreground:
        _paintComposition(canvas);
      case QaadaLogoVariant.icon:
        _paintTile(canvas, const Rect.fromLTWH(0, 0, 512, 512), 0);
        _paintComposition(canvas);
      case QaadaLogoVariant.badge:
        _paintBadgeShadow(canvas);
        _paintTile(canvas, const Rect.fromLTWH(20, 20, 472, 472), 104);
        _paintComposition(canvas);
    }

    canvas.restore();
  }

  // ── Tile ───────────────────────────────────────────────────────────

  void _paintBadgeShadow(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(20, 38, 472, 472),
        const Radius.circular(104),
      ),
      Paint()
        ..color = const Color(0xFF030F2C).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );
  }

  void _paintTile(Canvas canvas, Rect rect, double radius) {
    final tile = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.save();
    if (radius > 0) canvas.clipRRect(tile);

    // Flat Sidi Bou Said blue with a single warm glow behind the arch.
    canvas.drawRect(rect, Paint()..color = _blue);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 1.15,
          colors: [
            const Color(0xFF2B66D6).withValues(alpha: 0.85),
            const Color(0xFF2B66D6).withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0.4, 0.9),
          radius: 1.0,
          colors: [
            _blueDeep.withValues(alpha: 0),
            _blueNight.withValues(alpha: 0.85),
          ],
        ).createShader(rect),
    );

    _paintZellige(canvas);

    // Inner keyline that frames the arch like a Sidi Bou Said doorway.
    if (radius > 0) {
      canvas.drawRRect(
        tile.deflate(12),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = AppColors.accentGold.withValues(alpha: 0.55),
      );
      canvas.drawRRect(
        tile.deflate(24),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = _cream.withValues(alpha: 0.22),
      );
    }

    canvas.restore();
  }

  /// Large, quiet zellij star tiles in the corners (away from the arch so
  /// the mark stays clean at small sizes).
  void _paintZellige(Canvas canvas) {
    final fill = Paint()..color = Colors.white.withValues(alpha: 0.06);
    final gold = Paint()..color = AppColors.accentGold.withValues(alpha: 0.14);
    const spots = [
      (Offset(54, 54), 74.0, 44.0, true),
      (Offset(458, 54), 74.0, 44.0, false),
      (Offset(54, 458), 74.0, 44.0, true),
      (Offset(458, 458), 74.0, 44.0, false),
    ];
    for (final (centre, outer, inner, useGold) in spots) {
      canvas.drawPath(
        _khatam(centre, outer, inner),
        useGold ? gold : fill,
      );
      canvas.drawCircle(centre, 9, fill);
    }
    // Small diamonds at the cardinals.
    final diamond = Paint()..color = Colors.white.withValues(alpha: 0.10);
    for (final centre in const [
      Offset(256, 34),
      Offset(256, 478),
      Offset(30, 256),
      Offset(482, 256),
    ]) {
      canvas.drawPath(_diamond(centre, 9, 9), diamond);
    }
  }

  // ── Composition ────────────────────────────────────────────────────

  void _paintComposition(Canvas canvas) {
    // Cream speech-bubble tail: a soft comma that hangs below the arch and
    // merges with its bottom edge.
    final tail = Path()
      ..moveTo(178, 386)
      ..cubicTo(136, 402, 112, 430, 118, 452)
      ..cubicTo(150, 466, 214, 458, 268, 432)
      ..cubicTo(294, 420, 310, 410, 316, 398)
      ..cubicTo(264, 392, 214, 386, 178, 386)
      ..close();
    canvas.drawPath(
      tail,
      Paint()
        ..color = const Color(0xFF03102B).withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(tail, Paint()..color = _cream);

    // Arch: cream frame, gold keyline, blue interior.
    final arch = _archPath(const Rect.fromLTRB(100, 60, 412, 404));
    final inner = _archPath(const Rect.fromLTRB(124, 84, 388, 384));
    canvas.drawPath(arch, Paint()..color = _cream);
    canvas.drawPath(
      _archPath(const Rect.fromLTRB(112, 72, 400, 392)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = AppColors.accentGold,
    );
    // Interior: flat rich blue so the red mascot pops.
    canvas.drawPath(inner, Paint()..color = const Color(0xFF0B2A6E));
    canvas.drawPath(
      _archPath(const Rect.fromLTRB(132, 92, 380, 374)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _blue.withValues(alpha: 0.55),
    );

    canvas.save();
    canvas.clipPath(inner);

    // Central medallion: a clean warm disc behind the mascot.
    canvas.drawCircle(
      const Offset(256, 268),
      116,
      Paint()..color = const Color(0xFF1747A8),
    );
    canvas.drawCircle(
      const Offset(256, 268),
      116,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = AppColors.accentGold.withValues(alpha: 0.55),
    );

    _paintSparkles(canvas, behind: true);
    _paintTassel(canvas);
    _paintChechia(canvas);
    _paintJasmine(canvas, const Offset(330, 304), 0.64);
    _paintSparkles(canvas, behind: false);
    canvas.restore();

    // Crown jewel: a small saffron khatam at the top of the arch.
    canvas.drawPath(
      _khatam(const Offset(256, 68), 29, 15),
      Paint()..color = AppColors.accentGold,
    );
    canvas.drawCircle(const Offset(256, 68), 9, Paint()..color = _blueDeep);
    canvas.drawCircle(const Offset(256, 68), 4, Paint()..color = _cream);
  }

  Path _archPath(Rect rect) {
    final radius = rect.width / 2;
    return Path()
      ..moveTo(rect.left, rect.bottom - 26)
      ..lineTo(rect.left, rect.top + radius)
      ..arcToPoint(
        Offset(rect.right, rect.top + radius),
        radius: Radius.elliptical(radius, radius * 0.92),
        clockwise: true,
      )
      ..lineTo(rect.right, rect.bottom - 26)
      ..quadraticBezierTo(rect.right, rect.bottom, rect.right - 26, rect.bottom)
      ..lineTo(rect.left + 26, rect.bottom)
      ..quadraticBezierTo(rect.left, rect.bottom, rect.left, rect.bottom - 26)
      ..close();
  }

  // ── Chechia ────────────────────────────────────────────────────────

  void _paintChechia(Canvas canvas) {
    canvas.save();
    canvas.translate(252, 270);
    canvas.rotate(-0.08);
    canvas.translate(-252, -270);

    // Bold flat shadow.
    final shadow = Path()
      ..moveTo(170, 300)
      ..cubicTo(160, 244, 178, 196, 224, 182)
      ..cubicTo(252, 172, 280, 172, 308, 184)
      ..cubicTo(342, 200, 356, 250, 344, 304)
      ..quadraticBezierTo(338, 344, 300, 348)
      ..lineTo(206, 348)
      ..quadraticBezierTo(176, 346, 170, 300)
      ..close();
    canvas.drawPath(
      shadow.shift(const Offset(8, 12)),
      Paint()
        ..color = const Color(0xFF03102B).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // Body: the classic low, round felt chechia.
    final body = Path()
      ..moveTo(170, 300)
      ..cubicTo(160, 244, 178, 196, 224, 182)
      ..cubicTo(252, 172, 280, 172, 308, 184)
      ..cubicTo(342, 200, 356, 250, 344, 304)
      ..quadraticBezierTo(338, 344, 300, 348)
      ..lineTo(206, 348)
      ..quadraticBezierTo(176, 346, 170, 300)
      ..close();
    canvas.drawPath(body, Paint()..color = _red);

    // Subtle felt seam down the crown.
    canvas.drawPath(
      Path()
        ..moveTo(256, 186)
        ..quadraticBezierTo(252, 218, 254, 244),
      Paint()
        ..color = _redDeep.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

    // Left felt highlight arc.
    canvas.drawPath(
      Path()
        ..moveTo(190, 290)
        ..cubicTo(186, 246, 204, 214, 238, 202),
      Paint()
        ..color = const Color(0xFFE86060).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );

    // Rolled cuff: a deep curved band that wraps the bottom of the dome.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(
      Path()
        ..moveTo(150, 310)
        ..quadraticBezierTo(256, 334, 370, 310)
        ..lineTo(370, 380)
        ..lineTo(150, 380)
        ..close(),
      Paint()..color = _redDeep,
    );
    // Cuff stitch just above the roll.
    canvas.drawPath(
      Path()
        ..moveTo(164, 320)
        ..quadraticBezierTo(256, 340, 356, 320),
      Paint()
        ..color = const Color(0xFF6B0E0E).withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    // Cuff rim highlight.
    canvas.drawPath(
      Path()
        ..moveTo(170, 314)
        ..quadraticBezierTo(256, 332, 350, 314),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    canvas.restore();

    _paintFace(canvas);
    canvas.restore();
  }

  void _paintFace(Canvas canvas) {
    if (!showFace) return;
    final blink = blinkAmount.clamp(0.0, 1.0);
    final cheer = excitement.clamp(0.0, 1.0);
    final pupil = Offset(
      eyeOffset.dx.clamp(-7.0, 7.0),
      eyeOffset.dy.clamp(-5.0, 5.0),
    );

    // Cheeks.
    for (final cheek in const [Offset(204, 286), Offset(304, 286)]) {
      canvas.drawOval(
        Rect.fromCenter(center: cheek, width: 34, height: 20),
        Paint()..color = _pink.withValues(alpha: 0.7),
      );
    }

    for (final eye in const [Offset(222, 258), Offset(286, 258)]) {
      if (cheer > 0.58 && !shh) {
        canvas.drawPath(
          Path()
            ..moveTo(eye.dx - 18, eye.dy + 5)
            ..quadraticBezierTo(eye.dx, eye.dy - 18, eye.dx + 18, eye.dy + 5),
          Paint()
            ..color = _ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round,
        );
        continue;
      }
      final eyeHeight = 54 * (1 - blink * 0.86);
      canvas.drawOval(
        Rect.fromCenter(center: eye, width: 46, height: eyeHeight),
        Paint()..color = _cream,
      );
      if (blink < 0.82) {
        canvas.drawCircle(
          eye + const Offset(1, 2) + pupil,
          16,
          Paint()..color = _ink,
        );
        canvas.drawCircle(
          eye + const Offset(7, -5) + pupil,
          5.8,
          Paint()..color = Colors.white,
        );
      } else {
        canvas.drawLine(
          Offset(eye.dx - 15, eye.dy),
          Offset(eye.dx + 15, eye.dy),
          Paint()
            ..color = _ink
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    if (shh) {
      canvas.save();
      canvas.translate(254, 298);
      canvas.rotate(-0.05);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-14, -38, 14, 30),
          const Radius.circular(15),
        ),
        Paint()..color = _cream,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-9, -32, -2, -10),
          const Radius.circular(4),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );
      canvas.restore();
      return;
    }

    if (cheer > 0.28) {
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(254, 296),
          width: 36 + cheer * 14,
          height: 20 + cheer * 16,
        ),
        Paint()..color = _ink,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(254, 300 + cheer * 6),
          width: 24,
          height: 10 + cheer * 7,
        ),
        Paint()..color = _pink,
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(232, 290)
          ..quadraticBezierTo(254, 322, 280, 292),
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintTassel(Canvas canvas) {
    final sway = tasselSway.clamp(-0.25, 0.25);
    canvas.save();
    canvas.translate(330, 192);
    canvas.rotate(sway);
    canvas.translate(-330, -192);

    // Cord: a dark blue silk thread with a slight curl.
    canvas.drawPath(
      Path()
        ..moveTo(330, 192)
        ..cubicTo(374, 186, 398, 208, 396, 240),
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(330, 192), 9, Paint()..color = _ink);

    // Saffron bead.
    canvas.drawCircle(
      const Offset(396, 250),
      17,
      Paint()..color = AppColors.accentGold,
    );
    canvas.drawCircle(
      const Offset(392, 245),
      6,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // Teardrop tassel.
    final tassel = Path()
      ..moveTo(380, 268)
      ..quadraticBezierTo(374, 310, 388, 352)
      ..quadraticBezierTo(398, 376, 410, 352)
      ..quadraticBezierTo(420, 310, 414, 268)
      ..close();
    canvas.drawPath(tassel, Paint()..color = _blueDeep);
    canvas.drawPath(
      Path()
        ..moveTo(390, 282)
        ..quadraticBezierTo(388, 320, 398, 356),
      Paint()
        ..color = _cream.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    // Split the tassel tip into two strands.
    canvas.drawPath(
      Path()
        ..moveTo(398, 348)
        ..lineTo(398, 372),
      Paint()
        ..color = _blueNight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _paintJasmine(Canvas canvas, Offset centre, double scale) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.scale(scale);

    // Leaves.
    for (final (angle, length, width) in const [
      (0.55, 74.0, 24.0),
      (1.35, 62.0, 20.0),
    ]) {
      canvas.save();
      canvas.rotate(angle);
      canvas.drawPath(
        Path()
          ..moveTo(8, 0)
          ..quadraticBezierTo(length * 0.45, -width, length, 0)
          ..quadraticBezierTo(length * 0.45, width, 8, 0)
          ..close(),
        Paint()..color = _leaf,
      );
      canvas.drawPath(
        Path()
          ..moveTo(16, 0)
          ..quadraticBezierTo(length * 0.5, -2, length - 10, 0),
        Paint()
          ..color = _leafDeep
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.restore();
    }

    // Five cream petals with a clean dark outline so the flower pops on blue.
    for (var i = 0; i < 5; i++) {
      canvas.save();
      canvas.rotate(i * math.pi * 2 / 5 - 0.3);
      final petal = Path()
        ..moveTo(0, -6)
        ..quadraticBezierTo(24, -22, 14, -52)
        ..quadraticBezierTo(0, -66, -14, -52)
        ..quadraticBezierTo(-24, -22, 0, -6)
        ..close();
      canvas.drawPath(
        petal,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeJoin = StrokeJoin.round
          ..color = _blueNight,
      );
      canvas.drawPath(petal, Paint()..color = _cream);
      canvas.drawPath(
        Path()
          ..moveTo(1, -14)
          ..quadraticBezierTo(6, -34, 3, -50),
        Paint()
          ..color = _creamShade
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.restore();
    }

    // Golden heart.
    canvas.drawCircle(Offset.zero, 18, Paint()..color = _blueNight);
    canvas.drawCircle(Offset.zero, 13, Paint()..color = AppColors.accentGold);
    canvas.drawCircle(Offset.zero, 6, Paint()..color = AppColors.goldDeep);
    canvas.drawCircle(
      const Offset(-3, -3),
      2.8,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.restore();
  }

  void _paintSparkles(Canvas canvas, {required bool behind}) {
    if (behind) {
      final gold = Paint()..color = AppColors.accentGold;
      final white = Paint()..color = _cream.withValues(alpha: 0.9);
      canvas.drawPath(_star4(const Offset(158, 168), 16, 4.6), gold);
      canvas.drawPath(_star4(const Offset(358, 164), 14, 4.2), white);
      canvas.drawCircle(const Offset(150, 228), 5, white);
      canvas.drawCircle(const Offset(368, 222), 5, gold);
    } else if (excitement > 0.35) {
      final gold = Paint()..color = AppColors.accentGold;
      final white = Paint()..color = _cream.withValues(alpha: 0.9);
      canvas.drawPath(_star4(const Offset(368, 318), 11, 3.4), gold);
      canvas.drawPath(_star4(const Offset(146, 300), 10, 3.2), white);
      canvas.drawCircle(const Offset(258, 102), 5, gold);
    }
  }

  // ── Monochrome ─────────────────────────────────────────────────────

  void _paintMonochrome(Canvas canvas) {
    final white = Paint()..color = Colors.white;

    // Arch silhouette with the speech tail.
    final arch = _archPath(const Rect.fromLTRB(100, 60, 412, 404));
    final tail = Path()
      ..moveTo(178, 386)
      ..cubicTo(136, 402, 112, 430, 118, 452)
      ..cubicTo(150, 466, 214, 458, 268, 432)
      ..cubicTo(294, 420, 310, 410, 316, 398)
      ..cubicTo(264, 392, 214, 386, 178, 386)
      ..close();
    final frame = Path.combine(PathOperation.union, arch, tail);

    final matrix = Matrix4.identity()
      ..translateByDouble(252, 270, 0, 1)
      ..rotateZ(-0.08)
      ..translateByDouble(-252, -270, 0, 1);
    final chechiaPath = Path()
      ..moveTo(170, 300)
      ..cubicTo(160, 244, 178, 196, 224, 182)
      ..cubicTo(252, 172, 280, 172, 308, 184)
      ..cubicTo(342, 200, 356, 250, 344, 304)
      ..quadraticBezierTo(338, 344, 300, 348)
      ..lineTo(206, 348)
      ..quadraticBezierTo(176, 346, 170, 300)
      ..close();
    final chechia = chechiaPath.transform(matrix.storage);

    // Flower silhouette.
    final flower = Path();
    for (var i = 0; i < 5; i++) {
      final angle = i * math.pi * 2 / 5 - 0.3;
      final c = Offset(
        326 + math.cos(angle + math.pi / 2) * 24,
        326 + math.sin(angle + math.pi / 2) * 24,
      );
      flower.addOval(Rect.fromCenter(center: c, width: 30, height: 36));
    }
    flower.addOval(Rect.fromCircle(center: const Offset(326, 326), radius: 18));

    canvas.drawPath(frame, white);
    canvas.drawPath(chechia, white);
    canvas.drawPath(flower, white);
    canvas.drawPath(_khatam(const Offset(256, 68), 29, 15), white);
  }

  // ── Helpers ────────────────────────────────────────────────────────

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

  Path _star4(Offset centre, double outer, double inner) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 4;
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

  Path _diamond(Offset centre, double w, double h) => Path()
    ..moveTo(centre.dx, centre.dy - h)
    ..lineTo(centre.dx + w, centre.dy)
    ..lineTo(centre.dx, centre.dy + h)
    ..lineTo(centre.dx - w, centre.dy)
    ..close();

  @override
  bool shouldRepaint(QaadaLogoPainter oldDelegate) =>
      oldDelegate.variant != variant ||
      oldDelegate.blinkAmount != blinkAmount ||
      oldDelegate.eyeOffset != eyeOffset ||
      oldDelegate.tasselSway != tasselSway ||
      oldDelegate.excitement != excitement ||
      oldDelegate.shh != shh ||
      oldDelegate.showFace != showFace;
}

/// Logo mark + «قعدة» wordmark, optionally with the product tagline.
class QaadaLogoLockup extends StatelessWidget {
  const QaadaLogoLockup({
    super.key,
    this.markSize = 168,
    this.wordmarkHeight = 64,
    this.showTagline = true,
    this.onDark = true,
    this.interactiveChechia = true,
  });

  final double markSize;
  final double wordmarkHeight;
  final bool showTagline;
  final bool onDark;
  final bool interactiveChechia;

  @override
  Widget build(BuildContext context) {
    final foreground = onDark ? AppColors.cardFace : AppColors.primaryDeep;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (interactiveChechia)
          InteractiveQaadaChechia(size: markSize)
        else
          QaadaLogoMark(size: markSize),
        SizedBox(height: markSize * 0.10),
        QaadaWordmark(
          height: wordmarkHeight,
          color: foreground,
          accentColor: AppColors.accentGold,
          outlineColor: onDark ? AppColors.primaryDeep : null,
          outlineWidth: onDark ? 0.030 : null,
          shadowColor: onDark ? AppColors.primary : null,
          shadowOffset: const Offset(0, 5),
        ),
        if (showTagline) ...[
          const SizedBox(height: 8),
          Text(
            'لعبة اللمّة بالدارجة',
            textAlign: TextAlign.center,
            style: AppType.body.copyWith(
              color: foreground.withValues(alpha: 0.94),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ],
    );
  }
}

/// Elegant studio credit used on splash, home and onboarding.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({super.key, this.onDark = true, this.compact = false});

  final bool onDark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final muted = (onDark ? AppColors.cardFace : AppColors.primaryDeep)
        .withValues(alpha: 0.78);
    final line = AppColors.accentGold.withValues(alpha: onDark ? 0.72 : 0.9);
    return Semantics(
      label: 'Developed by ElkouzPROD',
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            _CreditLine(color: line, width: compact ? 22 : 34),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Developed by  ',
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: compact ? 11 : 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.15,
                          color: muted,
                        ),
                      ),
                      TextSpan(
                        text: 'ElkouzPROD',
                        style: TextStyle(
                          fontFamily: AppType.bodyFamily,
                          fontSize: compact ? 12 : 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.35,
                          color: AppColors.accentGold,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _CreditLine(color: line, width: compact ? 22 : 34),
          ],
        ),
      ),
    );
  }
}

class _CreditLine extends StatelessWidget {
  const _CreditLine({required this.color, required this.width});

  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: width, height: 1, color: color),
        const SizedBox(width: 5),
        Transform.rotate(
          angle: math.pi / 4,
          child: Container(width: 5, height: 5, color: color),
        ),
      ],
    );
  }
}
