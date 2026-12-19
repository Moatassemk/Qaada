import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../app_type.dart';
import 'interactive_qaada_chechia.dart';
import 'qaada_wordmark.dart';

/// Visual treatment for [QaadaLogoMark].
enum QaadaLogoVariant {
  /// Full-colour badge for splash, home and store artwork.
  badge,

  /// Full-bleed launcher-icon composition.
  icon,

  /// One-colour silhouette for Android themed/adaptive icons.
  monochrome,
}

/// The Qaada logo mark.
///
/// A smiling red chechia sits inside a Sidi Bou Said blue Tunisian arch.
/// Two fanned game cards and a saffron khatam star complete the story:
/// Tunisia, the gathering, and the game. The geometry is deliberately
/// bold enough to remain recognisable at launcher-icon size.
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

  @override
  Widget build(BuildContext context) {
    if (variant == QaadaLogoVariant.badge) {
      // شعار التطبيق: الشاشية والياسمينة على الأزرق.
      return Semantics(
        label: 'شعار قعدة',
        image: true,
        child: SizedBox.square(
          dimension: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.22),
            child: Image.asset(
              'assets/brand/app_icon_1024.png',
              width: size,
              height: size,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              isAntiAlias: true,
              gaplessPlayback: true,
            ),
          ),
        ),
      );
    }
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
          ),
        ),
      ),
    );
  }
}

/// Paints the Qaada mark. This is the vector source of truth for generated
/// launcher/store PNGs; see `tool/brand/render_logo_test.dart`.
class QaadaLogoPainter extends CustomPainter {
  const QaadaLogoPainter({
    this.variant = QaadaLogoVariant.badge,
    this.blinkAmount = 0,
    this.eyeOffset = Offset.zero,
    this.tasselSway = 0,
    this.excitement = 0,
    this.shh = false,
  });

  final QaadaLogoVariant variant;
  final double blinkAmount;
  final Offset eyeOffset;
  final double tasselSway;
  final double excitement;
  final bool shh;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 512, size.height / 512);

    if (variant == QaadaLogoVariant.monochrome) {
      _paintMonochrome(canvas);
    } else if (variant == QaadaLogoVariant.icon) {
      _paintAppIcon(canvas);
    } else {
      _paintBadge(canvas);
    }
    canvas.restore();
  }

  /// Compact launcher mark inspired by the new brand board:
  /// red Tunisian chechia + speech-tail + jasmine on patterned Qaada blue.
  /// The full mascot/arch stays reserved for the splash and primary logo.
  void _paintAppIcon(Canvas canvas) {
    final rect = const Rect.fromLTWH(0, 0, 512, 512);
    final rounded = RRect.fromRectAndRadius(rect, const Radius.circular(104));
    canvas.drawRRect(
      rounded,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1761B5), Color(0xFF082B65)],
        ).createShader(rect),
    );

    // Low-contrast Tunisian zellij texture.
    final pattern = Paint()
      ..color = const Color(0xFF6EA2E2).withValues(alpha: 0.13);
    for (final centre in const [
      Offset(78, 72), Offset(434, 72), Offset(78, 440), Offset(434, 440),
      Offset(256, 40), Offset(256, 472),
    ]) {
      canvas.drawPath(_khatam(centre, 46, 34), pattern);
    }

    // Cream speech bubble, with a pointed lower-left tail.
    final bubble = Path()
      ..moveTo(112, 288)
      ..cubicTo(82, 260, 88, 204, 120, 178)
      ..cubicTo(154, 148, 354, 144, 392, 180)
      ..cubicTo(426, 214, 418, 294, 382, 322)
      ..cubicTo(354, 344, 278, 350, 218, 340)
      ..lineTo(152, 404)
      ..lineTo(176, 330)
      ..cubicTo(148, 320, 128, 306, 112, 288)
      ..close();
    canvas.drawPath(bubble, Paint()..color = const Color(0xFFFFF4E2));
    canvas.drawPath(
      bubble,
      Paint()
        ..color = const Color(0xFF082B65).withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );

    // The iconic red chechia, simplified for legibility at small sizes.
    canvas.save();
    canvas.translate(256, 242);
    canvas.rotate(-0.12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-132, -92, 132, 62),
        const Radius.circular(54),
      ),
      Paint()..color = const Color(0xFF8D101C),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-120, -82, 120, 48),
        const Radius.circular(48),
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE51B2B), Color(0xFFB50D20)],
        ).createShader(const Rect.fromLTRB(-132, -92, 132, 62)),
    );
    canvas.restore();

    // Black tassel, deliberately kept simple at launcher scale.
    canvas.drawCircle(const Offset(368, 174), 14, Paint()..color = const Color(0xFF171923));
    canvas.drawPath(
      Path()
        ..moveTo(370, 180)
        ..quadraticBezierTo(402, 212, 394, 260)
        ..lineTo(426, 294)
        ..quadraticBezierTo(410, 310, 392, 296)
        ..lineTo(372, 260)
        ..quadraticBezierTo(378, 222, 354, 198)
        ..close(),
      Paint()..color = const Color(0xFF171923),
    );

    // Jasmine blossom and leaves: white petals with a warm gold centre.
    canvas.save();
    canvas.translate(350, 354);
    canvas.rotate(-0.18);
    final petal = Paint()..color = const Color(0xFFFFFEF8);
    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.rotate(i * math.pi / 3);
      canvas.drawOval(
        const Rect.fromLTRB(-18, -62, 18, -12),
        petal,
      );
      canvas.restore();
    }
    canvas.drawCircle(const Offset(0, -30), 11, Paint()..color = AppColors.accentGold);
    canvas.drawPath(
      Path()
        ..moveTo(28, 10)
        ..quadraticBezierTo(72, -18, 88, 18)
        ..quadraticBezierTo(56, 54, 28, 10)
        ..close(),
      Paint()..color = const Color(0xFF6B9F2A),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-18, 24)
        ..quadraticBezierTo(-66, 4, -70, 42)
        ..quadraticBezierTo(-42, 66, -18, 24)
        ..close(),
      Paint()..color = const Color(0xFF4C8424),
    );
    canvas.restore();

    for (final point in const [Offset(120, 360), Offset(430, 142), Offset(448, 356)]) {
      canvas.drawPath(_khatam(point, 12, 4), Paint()..color = AppColors.accentGold);
    }
  }

  void _paintBadge(Canvas canvas) {
    const centre = Offset(256, 256);

    // Circular medallion base gives the primary mark a badge/emblem use.
    canvas.drawCircle(centre, 238, Paint()..color = AppColors.accentGold);
    canvas.drawCircle(centre, 226, Paint()..color = AppColors.primaryDeep);
    canvas.drawCircle(centre, 214, Paint()..color = AppColors.surfaceRaised);
    canvas.drawCircle(
      centre,
      207,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );

    // Saffron khatam halo: the geometric signature behind the arch.
    canvas.drawPath(
      _khatam(centre, 190, 150),
      Paint()
        ..color = AppColors.accentGold.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeJoin = StrokeJoin.round,
    );

    // Tunisian arch: blue band, cream interior, gold bead ring.
    final arch = _archPath(const Rect.fromLTRB(112, 76, 400, 442));
    final innerArch = _archPath(const Rect.fromLTRB(132, 96, 380, 422));
    canvas.drawPath(arch, Paint()..color = AppColors.primary);
    canvas.drawPath(innerArch, Paint()..color = AppColors.surfaceRaised);
    _paintArchDots(canvas);

    canvas.save();
    canvas.clipPath(innerArch);
    _paintCards(canvas);
    _paintChechia(canvas);
    canvas.restore();

    // Crown star, echoing the two gold dots in the wordmark.
    canvas.drawPath(
      _khatam(const Offset(256, 116), 25, 18),
      Paint()..color = AppColors.accentGold,
    );
    canvas.drawCircle(
      const Offset(256, 116),
      5,
      Paint()..color = AppColors.primaryDeep,
    );
  }

  void _paintArchDots(Canvas canvas) {
    final path = _archPath(const Rect.fromLTRB(122, 86, 390, 432));
    final paint = Paint()..color = AppColors.accentGold;
    for (final metric in path.computeMetrics()) {
      for (var d = 14.0; d < metric.length; d += 28) {
        final tangent = metric.getTangentForOffset(d);
        if (tangent != null) canvas.drawCircle(tangent.position, 4.2, paint);
      }
    }
  }

  void _paintCards(Canvas canvas) {
    _paintCard(
      canvas,
      centre: const Offset(174, 356),
      angle: -0.34,
      fill: AppColors.primary,
      mark: AppColors.accentGold,
    );
    _paintCard(
      canvas,
      centre: const Offset(338, 356),
      angle: 0.34,
      fill: AppColors.accentGold,
      mark: AppColors.primaryDeep,
    );
  }

  void _paintCard(
    Canvas canvas, {
    required Offset centre,
    required double angle,
    required Color fill,
    required Color mark,
  }) {
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate(angle);
    final rect = RRect.fromRectAndRadius(
      const Rect.fromLTRB(-58, -84, 58, 84),
      const Radius.circular(18),
    );
    canvas.drawRRect(rect, Paint()..color = fill);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = AppColors.surfaceRaised
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    canvas.drawPath(_khatam(Offset.zero, 25, 18), Paint()..color = mark);
    canvas.restore();
  }

  void _paintChechia(Canvas canvas) {
    // Tassel cord and skirt. It pivots from the cuff so idle/reaction
    // animation feels physical without moving the static identity.
    canvas.save();
    canvas.translate(318, 178);
    canvas.rotate(tasselSway.clamp(-0.35, 0.35));
    canvas.translate(-318, -178);
    final cord = Paint()
      ..color = AppColors.primaryDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(318, 178)
        ..cubicTo(374, 172, 386, 232, 372, 296),
      cord,
    );
    canvas.drawCircle(
      const Offset(318, 178),
      8,
      Paint()..color = AppColors.primaryDeep,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(356, 288, 388, 310),
        const Radius.circular(7),
      ),
      Paint()..color = AppColors.accentGold,
    );
    canvas.drawPath(
      Path()
        ..moveTo(362, 308)
        ..lineTo(384, 314)
        ..lineTo(390, 378)
        ..quadraticBezierTo(374, 394, 358, 378)
        ..close(),
      Paint()..color = AppColors.primaryDeep,
    );
    canvas.restore();

    // Body.
    final body = Path()
      ..moveTo(176, 202)
      ..quadraticBezierTo(256, 184, 336, 202)
      ..lineTo(354, 386)
      ..quadraticBezierTo(358, 424, 316, 424)
      ..lineTo(196, 424)
      ..quadraticBezierTo(154, 424, 158, 386)
      ..close();
    canvas.drawPath(body, Paint()..color = AppColors.danger);

    // Rolled cuff.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(162, 158, 350, 220),
        const Radius.circular(30),
      ),
      Paint()..color = AppColors.dangerDeep,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(178, 166, 334, 184),
        const Radius.circular(9),
      ),
      Paint()..color = AppColors.danger.withValues(alpha: 0.62),
    );

    // Soft highlight and cheeks.
    canvas.save();
    canvas.translate(198, 310);
    canvas.rotate(-0.04);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-9, -72, 10, 74),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFFD9563C).withValues(alpha: 0.58),
    );
    canvas.restore();
    for (final x in [196.0, 316.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 342), width: 38, height: 22),
        Paint()..color = const Color(0xFFF08E7E).withValues(alpha: 0.62),
      );
    }

    _paintFace(canvas);
    if (excitement > 0.08) _paintSparkles(canvas);
  }

  void _paintFace(Canvas canvas) {
    final blink = blinkAmount.clamp(0.0, 1.0);
    final cheer = excitement.clamp(0.0, 1.0);
    final pupilOffset = Offset(
      eyeOffset.dx.clamp(-7.0, 7.0),
      eyeOffset.dy.clamp(-5.0, 5.0),
    );

    // Face: large, friendly and legible at 48 px.
    for (final x in [222.0, 290.0]) {
      if (cheer > 0.58 && !shh) {
        canvas.drawPath(
          Path()
            ..moveTo(x - 22, 308)
            ..quadraticBezierTo(x, 282, x + 22, 308),
          Paint()
            ..color = AppColors.primaryDeep
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round,
        );
        continue;
      }
      final eyeHeight = 60 * (1 - blink * 0.86);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 302), width: 54, height: eyeHeight),
        Paint()..color = const Color(0xFFFFF1D9),
      );
      if (blink < 0.82) {
        canvas.drawCircle(
          Offset(x + 3, 305) + pupilOffset,
          16,
          Paint()..color = AppColors.primaryDeep,
        );
        canvas.drawCircle(
          Offset(x + 9, 298) + pupilOffset,
          6,
          Paint()..color = const Color(0xFFFFF1D9),
        );
      } else {
        canvas.drawLine(
          Offset(x - 18, 303),
          Offset(x + 18, 303),
          Paint()
            ..color = AppColors.primaryDeep
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    if (shh) {
      canvas.save();
      canvas.translate(256, 358);
      canvas.rotate(-0.08);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-16, -42, 16, 32),
          const Radius.circular(17),
        ),
        Paint()..color = const Color(0xFFFFF1D9),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTRB(-12, -37, -3, -12),
          const Radius.circular(5),
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );
      canvas.restore();
      return;
    }

    if (cheer > 0.28) {
      final mouth = Rect.fromCenter(
        center: const Offset(256, 360),
        width: 34 + cheer * 14,
        height: 18 + cheer * 24,
      );
      canvas.drawOval(mouth, Paint()..color = AppColors.primaryDeep);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(256, 360 + cheer * 10),
          width: 24,
          height: 12 + cheer * 8,
        ),
        Paint()..color = const Color(0xFFE9736C),
      );
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(238, 356)
          ..quadraticBezierTo(256, 372, 274, 356),
        Paint()
          ..color = AppColors.primaryDeep
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintSparkles(Canvas canvas) {
    final alpha = excitement.clamp(0.0, 1.0);
    final paint = Paint()
      ..color = AppColors.accentGold.withValues(alpha: alpha);
    for (final (x, y, r) in const [
      (154.0, 166.0, 15.0),
      (366.0, 150.0, 18.0),
      (382.0, 252.0, 11.0),
      (142.0, 272.0, 10.0),
    ]) {
      canvas.drawPath(_khatam(Offset(x, y), r, r * 0.38), paint);
    }
  }

  void _paintMonochrome(Canvas canvas) {
    final paint = Paint()..color = Colors.white;
    canvas.drawPath(_khatam(const Offset(256, 256), 218, 166), paint);
    final arch = _archPath(const Rect.fromLTRB(132, 92, 380, 430));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        _khatam(const Offset(256, 256), 218, 166),
        arch,
      ),
      paint,
    );
    // Chechia silhouette inside the arch cut-out.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(178, 168, 334, 224),
        const Radius.circular(28),
      ),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(190, 214)
        ..lineTo(322, 214)
        ..lineTo(338, 392)
        ..quadraticBezierTo(338, 420, 308, 420)
        ..lineTo(204, 420)
        ..quadraticBezierTo(174, 420, 174, 392)
        ..close(),
      paint,
    );
  }

  Path _archPath(Rect rect) {
    final radius = rect.width / 2;
    return Path()
      ..moveTo(rect.left, rect.bottom - 24)
      ..lineTo(rect.left, rect.top + radius)
      ..arcToPoint(
        Offset(rect.right, rect.top + radius),
        radius: Radius.elliptical(radius, radius * 0.92),
        clockwise: true,
      )
      ..lineTo(rect.right, rect.bottom - 24)
      ..quadraticBezierTo(rect.right, rect.bottom, rect.right - 24, rect.bottom)
      ..lineTo(rect.left + 24, rect.bottom)
      ..quadraticBezierTo(rect.left, rect.bottom, rect.left, rect.bottom - 24)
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
  bool shouldRepaint(QaadaLogoPainter oldDelegate) =>
      oldDelegate.variant != variant ||
      oldDelegate.blinkAmount != blinkAmount ||
      oldDelegate.eyeOffset != eyeOffset ||
      oldDelegate.tasselSway != tasselSway ||
      oldDelegate.excitement != excitement ||
      oldDelegate.shh != shh;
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
        SizedBox(height: markSize * 0.08),
        QaadaWordmark(
          height: wordmarkHeight,
          color: foreground,
          accentColor: AppColors.accentGold,
          shadowColor: onDark ? AppColors.primary : null,
          shadowOffset: const Offset(0, 5),
        ),
        if (showTagline) ...[
          const SizedBox(height: 6),
          Text(
            'اللمّة التونسية على أصولها',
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

/// Elegant studio credit used on the splash screen only.
class DeveloperCredit extends StatelessWidget {
  const DeveloperCredit({
    super.key,
    this.onDark = true,
    this.compact = false,
    this.showBadge = false,
  });

  final bool onDark;
  final bool compact;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    if (showBadge) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/brand/sada_digital.webp',
            height: compact ? 38 : 46,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 4),
          _CreditText(compact: compact, onDark: onDark),
        ],
      );
    }
    final line = AppColors.accentGold.withValues(alpha: onDark ? 0.72 : 0.9);
    return Semantics(
      label: 'Developed by SADA Digital',
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            _CreditLine(color: line, width: compact ? 22 : 34),
            const SizedBox(width: 8),
            _CreditText(compact: compact, onDark: onDark),
            const SizedBox(width: 8),
            _CreditLine(color: line, width: compact ? 22 : 34),
          ],
        ),
      ),
    );
  }
}

class _CreditText extends StatelessWidget {
  const _CreditText({required this.compact, required this.onDark});
  final bool compact;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final muted = (onDark ? AppColors.cardFace : AppColors.primaryDeep)
        .withValues(alpha: 0.78);
    return Flexible(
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
                text: 'SADA DIGITAL',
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
