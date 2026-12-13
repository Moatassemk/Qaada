import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The mihrab arch used for the hero mascot and the game card.
///
/// A blue band, a ring of gold dots, a cream interior and an optional gold
/// crown star. The child is clipped to the inside of the arch.
class ArchFrame extends StatelessWidget {
  const ArchFrame({
    super.key,
    required this.child,
    this.frameColor = AppColors.primary,
    this.dotColor = AppColors.accentGold,
    this.innerColor = AppColors.cardFace,
    this.band = AppStroke.arch,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 14),
    this.showCrownStar = false,
    this.watermark = true,
    this.topFactor = 0.46,
  });

  final Widget child;
  final Color frameColor;
  final Color dotColor;
  final Color innerColor;
  final double band;
  final EdgeInsetsGeometry padding;
  final bool showCrownStar;
  final bool watermark;
  final double topFactor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final resolved = padding.resolve(Directionality.of(context));
        final starInset = showCrownStar ? 24.0 : 0.0;
        return CustomPaint(
          painter: _ArchPainter(
            frameColor: frameColor,
            dotColor: dotColor,
            innerColor: innerColor,
            band: band,
            showCrownStar: showCrownStar,
            watermark: watermark,
            topFactor: topFactor,
          ),
          child: ClipPath(
            clipper: _ArchClipper(band: band, topFactor: topFactor),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                band + resolved.left,
                band + resolved.top + starInset,
                band + resolved.right,
                band + resolved.bottom,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Arch outline that fills [size] inside a uniform [inset].
Path archPath(
  Size size, {
  double inset = 0,
  double topFactor = 0.46,
  double bottomRadius = 22,
}) {
  final left = inset;
  final top = inset;
  final right = size.width - inset;
  final bottom = size.height - inset;
  final width = math.max(0.0, right - left);
  final height = math.max(0.0, bottom - top);
  final radius = math.min(width * 0.5, height * topFactor);
  final corner = math.min(bottomRadius, math.min(width, height) * 0.2);

  final path = Path()
    ..moveTo(left, bottom - corner)
    ..lineTo(left, top + radius)
    ..arcToPoint(
      Offset(right, top + radius),
      radius: Radius.elliptical(width / 2, math.max(radius, 1)),
      clockwise: true,
    )
    ..lineTo(right, bottom - corner)
    ..quadraticBezierTo(right, bottom, right - corner, bottom)
    ..lineTo(left + corner, bottom)
    ..quadraticBezierTo(left, bottom, left, bottom - corner)
    ..close();
  return path;
}

class _ArchClipper extends CustomClipper<Path> {
  const _ArchClipper({required this.band, required this.topFactor});

  final double band;
  final double topFactor;

  @override
  Path getClip(Size size) => archPath(size, inset: band, topFactor: topFactor);

  @override
  bool shouldReclip(_ArchClipper oldClipper) =>
      oldClipper.band != band || oldClipper.topFactor != topFactor;
}

class _ArchPainter extends CustomPainter {
  const _ArchPainter({
    required this.frameColor,
    required this.dotColor,
    required this.innerColor,
    required this.band,
    required this.showCrownStar,
    required this.watermark,
    required this.topFactor,
  });

  final Color frameColor;
  final Color dotColor;
  final Color innerColor;
  final double band;
  final bool showCrownStar;
  final bool watermark;
  final double topFactor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final outer = archPath(size, topFactor: topFactor);
    final inner = archPath(size, inset: band, topFactor: topFactor);

    canvas.drawPath(
      outer.shift(const Offset(0, 6)),
      Paint()
        ..color = AppColors.primaryDeep.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(outer, Paint()..color = frameColor);
    canvas.drawPath(inner, Paint()..color = innerColor);

    if (watermark) {
      canvas
        ..save()
        ..clipPath(inner);
      final centre = Offset(size.width / 2, size.height * 0.42);
      final radius = math.min(size.width, size.height) * 0.27;
      canvas.drawPath(
        _star(centre, radius, radius * 0.42),
        Paint()..color = AppColors.outlineStrong.withValues(alpha: 0.16),
      );
      canvas.restore();
    }

    // Gold dots ride inside the band.
    final dotPath = archPath(
      size,
      inset: band * 0.55,
      topFactor: topFactor,
    );
    final dotPaint = Paint()..color = dotColor;
    const spacing = 22.0;
    for (final metric in dotPath.computeMetrics()) {
      for (var distance = spacing * 0.5;
          distance < metric.length;
          distance += spacing) {
        final tangent = metric.getTangentForOffset(distance);
        if (tangent == null) continue;
        canvas.drawCircle(tangent.position, 2.7, dotPaint);
      }
    }

    if (showCrownStar) {
      final centre = Offset(size.width / 2, band + 27);
      canvas.drawPath(
        _star(centre, 13, 6),
        Paint()..color = dotColor,
      );
    }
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
  bool shouldRepaint(_ArchPainter oldDelegate) =>
      oldDelegate.frameColor != frameColor ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.innerColor != innerColor ||
      oldDelegate.band != band ||
      oldDelegate.showCrownStar != showCrownStar ||
      oldDelegate.watermark != watermark ||
      oldDelegate.topFactor != topFactor;
}
