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
/// Approved 2026 identity: a smiling boy in a red chechia peeks from a
/// Sidi Bou Said blue Tunisian arch, jasmine beside him and a saffron
/// khatam star above. The icon variant is the red chechia speech bubble
/// with a jasmine flower on deep blue. Bold enough for launcher size.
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
      _paintIconGround(canvas);
      _paintSpeechChechia(canvas);
    } else {
      _paintBadge(canvas);
    }
    canvas.restore();
  }

  void _paintIconGround(Canvas canvas) {
    final rect = const Rect.fromLTWH(0, 0, 512, 512);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF123473), AppColors.primaryDeep],
        ).createShader(rect),
    );

    // A restrained zellij star field, kept away from the central badge.
    final pattern = Paint()..color = AppColors.primary.withValues(alpha: 0.34);
    for (final centre in const [
      Offset(52, 58),
      Offset(460, 58),
      Offset(52, 454),
      Offset(460, 454),
      Offset(256, 34),
      Offset(256, 478),
    ]) {
      canvas.drawPath(_khatam(centre, 34, 25), pattern);
    }
  }

  void _paintBadge(Canvas canvas) {
    const centre = Offset(256, 256);

    // Saffron khatam halo: the geometric signature behind the arch.
    canvas.drawPath(
      _khatam(centre, 226, 173),
      Paint()
        ..color = AppColors.accentGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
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
    _paintBoy(canvas);
    canvas.restore();
    _paintJasmine(canvas, const Offset(128, 392), 1.0);
    // Window sill the boy leans on, with his hands.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(104, 414, 408, 452),
        const Radius.circular(14),
      ),
      Paint()..color = AppColors.jasmine,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(104, 414, 408, 452),
        const Radius.circular(14),
      ),
      Paint()
        ..color = AppColors.accentGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    for (final x in [196.0, 316.0]) {
      canvas.drawCircle(
          Offset(x, 420), 21, Paint()..color = const Color(0xFFFFC48F));
    }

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

  void _paintBoy(Canvas canvas) {
    const skin = Color(0xFFFFC48F);
    // Ears and face.
    for (final x in [164.0, 348.0]) {
      canvas.drawCircle(Offset(x, 318), 26, Paint()..color = skin);
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(256, 322), width: 196, height: 208),
      Paint()..color = skin,
    );
    // Hair fringe under the chechia.
    canvas.drawPath(
      Path()
        ..moveTo(176, 262)
        ..quadraticBezierTo(256, 214, 336, 262)
        ..quadraticBezierTo(300, 238, 256, 252)
        ..quadraticBezierTo(212, 238, 176, 262)
        ..close(),
      Paint()..color = const Color(0xFF2A1A12),
    );
    // Chechia hat with rolled cuff.
    canvas.drawPath(
      Path()
        ..moveTo(172, 238)
        ..quadraticBezierTo(180, 150, 256, 146)
        ..quadraticBezierTo(332, 150, 340, 238)
        ..close(),
      Paint()..color = AppColors.harissaBright,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(164, 222, 348, 262),
        const Radius.circular(20),
      ),
      Paint()..color = AppColors.dangerDeep,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(184, 158, 236, 214),
        const Radius.circular(12),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
    // Tassel, pivoting with idle/reaction sway.
    canvas.save();
    canvas.translate(330, 168);
    canvas.rotate(tasselSway.clamp(-0.35, 0.35));
    canvas.translate(-330, -168);
    canvas.drawPath(
      Path()
        ..moveTo(330, 168)
        ..cubicTo(384, 164, 394, 224, 382, 282),
      Paint()
        ..color = AppColors.primaryDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
        const Offset(330, 168), 9, Paint()..color = AppColors.primaryDeep);
    canvas.drawPath(
      Path()
        ..moveTo(368, 280)
        ..lineTo(396, 286)
        ..lineTo(402, 348)
        ..quadraticBezierTo(384, 362, 366, 348)
        ..close(),
      Paint()..color = AppColors.primaryDeep,
    );
    canvas.restore();
    // Cheeks, brows, nose.
    for (final x in [196.0, 316.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 352), width: 40, height: 22),
        Paint()..color = const Color(0xFFF08E7E).withValues(alpha: 0.65),
      );
      canvas.drawPath(
        Path()
          ..moveTo(x - 24, 272)
          ..quadraticBezierTo(x, 260, x + 24, 272),
        Paint()
          ..color = const Color(0xFF2A1A12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(256, 322)
        ..quadraticBezierTo(266, 338, 254, 344),
      Paint()
        ..color = const Color(0xFFE09A63)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    _paintFace(canvas);
    if (excitement > 0.08) _paintSparkles(canvas);
  }

  void _paintJasmine(Canvas canvas, Offset c, double scale) {
    final leaf = Paint()..color = AppColors.jasmineLeaf;
    for (final a in [-0.8, -0.2, 0.5]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      canvas.scale(scale);
      canvas.drawOval(const Rect.fromLTWH(6, -8, 44, 16), leaf);
      canvas.restore();
    }
    final petal = Paint()..color = AppColors.jasmine;
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5 - math.pi / 2;
      canvas.drawCircle(
        c + Offset(17 * scale * math.cos(a), 17 * scale * math.sin(a)),
        15 * scale,
        petal,
      );
    }
    canvas.drawCircle(c, 8 * scale, Paint()..color = AppColors.accentGold);
  }

  /// Icon identity: red chechia as a speech bubble + jasmine, deep blue.
  void _paintSpeechChechia(Canvas canvas) {
    // White speech-bubble tail outline.
    canvas.drawPath(
      Path()
        ..moveTo(150, 372)
        ..quadraticBezierTo(220, 446, 330, 420)
        ..quadraticBezierTo(286, 452, 252, 486)
        ..quadraticBezierTo(300, 500, 392, 446),
      Paint()
        ..color = AppColors.jasmine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..strokeCap = StrokeCap.round,
    );
    // Chechia body.
    canvas.drawPath(
      Path()
        ..moveTo(116, 356)
        ..quadraticBezierTo(104, 176, 196, 142)
        ..quadraticBezierTo(300, 112, 392, 150)
        ..quadraticBezierTo(408, 250, 398, 356)
        ..quadraticBezierTo(256, 392, 116, 356)
        ..close(),
      Paint()..color = AppColors.harissaBright,
    );
    canvas.drawPath(
      Path()
        ..moveTo(150, 330)
        ..quadraticBezierTo(150, 200, 205, 168)
        ..quadraticBezierTo(178, 250, 186, 338)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.20),
    );
    // Tassel.
    canvas.drawPath(
      Path()
        ..moveTo(368, 138)
        ..cubicTo(430, 128, 452, 196, 440, 262),
      Paint()
        ..color = AppColors.primaryDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
        const Offset(368, 138), 11, Paint()..color = AppColors.primaryDeep);
    canvas.drawPath(
      Path()
        ..moveTo(422, 260)
        ..lineTo(458, 268)
        ..lineTo(466, 344)
        ..quadraticBezierTo(442, 360, 420, 344)
        ..close(),
      Paint()..color = AppColors.primaryDeep,
    );
    _paintJasmine(canvas, const Offset(382, 402), 1.35);
    canvas.drawPath(_khatam(const Offset(92, 104), 20, 13),
        Paint()..color = AppColors.accentGold);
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
            'لمة • لعب • ضحك',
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
                          color:
                              onDark ? AppColors.accentGold : AppColors.team4,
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
