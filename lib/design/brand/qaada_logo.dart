import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../app_type.dart';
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
  });

  final double size;
  final QaadaLogoVariant variant;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'شعار قعدة',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: QaadaLogoPainter(variant: variant)),
      ),
    );
  }
}

/// Paints the Qaada mark. This is the vector source of truth for generated
/// launcher/store PNGs; see `tool/brand/render_logo_test.dart`.
class QaadaLogoPainter extends CustomPainter {
  const QaadaLogoPainter({this.variant = QaadaLogoVariant.badge});

  final QaadaLogoVariant variant;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 512, size.height / 512);

    if (variant == QaadaLogoVariant.monochrome) {
      _paintMonochrome(canvas);
    } else {
      if (variant == QaadaLogoVariant.icon) _paintIconGround(canvas);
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
    // Tassel cord and skirt.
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

    // Face: large, friendly and legible at 48 px.
    for (final x in [222.0, 290.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 302), width: 54, height: 60),
        Paint()..color = const Color(0xFFFFF1D9),
      );
      canvas.drawCircle(
        Offset(x + 3, 305),
        16,
        Paint()..color = AppColors.primaryDeep,
      );
      canvas.drawCircle(
        Offset(x + 9, 298),
        6,
        Paint()..color = const Color(0xFFFFF1D9),
      );
    }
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
      oldDelegate.variant != variant;
}

/// Logo mark + «قعدة» wordmark, optionally with the product tagline.
class QaadaLogoLockup extends StatelessWidget {
  const QaadaLogoLockup({
    super.key,
    this.markSize = 168,
    this.wordmarkHeight = 64,
    this.showTagline = true,
    this.onDark = true,
  });

  final double markSize;
  final double wordmarkHeight;
  final bool showTagline;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final foreground = onDark ? AppColors.cardFace : AppColors.primaryDeep;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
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
