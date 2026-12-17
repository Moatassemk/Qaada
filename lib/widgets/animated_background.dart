import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'fun_motion.dart';
import 'zellij_pattern.dart';

/// Full-screen ground: brand gradient plus the eight-point star field.
///
/// The star colours follow the gradient: light stars on night screens, warm
/// beige stars on the cream screens.
class AnimatedBackground extends StatelessWidget {
  const AnimatedBackground({
    super.key,
    required this.child,
    this.gradient,
    this.patternOpacity,
  });

  final Widget child;
  final Gradient? gradient;
  final double? patternOpacity;

  @override
  Widget build(BuildContext context) {
    final ground = gradient ?? AppGradients.primary;
    final night = ground.colors.first.computeLuminance() < 0.25;
    return Container(
      decoration: BoxDecoration(gradient: ground),
      child: Stack(
        children: [
          Positioned.fill(
            child: QaadaEntrance(
              duration: const Duration(milliseconds: 650),
              offset: Offset.zero,
              beginScale: 1.025,
              child: ZellijPattern(
                primaryColor:
                    night ? AppColors.zelligeSecondary : AppColors.patternLight,
                secondaryColor:
                    night ? AppColors.primary : AppColors.outlineStrong,
                opacity: patternOpacity ?? (night ? 0.30 : 0.55),
                tileSize: night ? 78 : 56,
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primaryDeep
                        .withValues(alpha: night ? 0.18 : 0.04),
                    AppColors.transparent,
                    AppColors.transparent,
                    AppColors.primaryDeep
                        .withValues(alpha: night ? 0.12 : 0.03),
                  ],
                  stops: const [0.0, 0.3, 0.7, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _JasmineArchPainter(night: night),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Jasmine sprigs and a faint Tunisian arch in opposite corners: the
/// mechmoum signature from the approved brand mockup, on every screen.
class _JasmineArchPainter extends CustomPainter {
  const _JasmineArchPainter({required this.night});
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    final archPaint = Paint()
      ..color = (night ? AppColors.accentGold : AppColors.primary)
          .withValues(alpha: night ? 0.16 : 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final arch = Path()
      ..moveTo(size.width - 118, 150)
      ..lineTo(size.width - 118, 74)
      ..arcToPoint(Offset(size.width - 18, 74),
          radius: const Radius.elliptical(50, 46))
      ..lineTo(size.width - 18, 150);
    canvas.drawPath(arch, archPaint);
    _sprig(canvas, const Offset(26, 34), night);
    _sprig(canvas, Offset(size.width - 30, size.height - 38), night);
  }

  void _sprig(Canvas canvas, Offset c, bool night) {
    final leaf = Paint()
      ..color = AppColors.jasmineLeaf.withValues(alpha: night ? 0.55 : 0.4);
    for (final a in [-0.7, 0.0, 0.7]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      canvas.drawOval(const Rect.fromLTWH(4, -5, 26, 10), leaf);
      canvas.restore();
    }
    final petal = Paint()
      ..color = AppColors.jasmine.withValues(alpha: night ? 0.92 : 0.85);
    for (var i = 0; i < 5; i++) {
      final a = i * 1.2566;
      canvas.drawCircle(c + Offset(9 * math.cos(a), 9 * math.sin(a)), 7, petal);
    }
    canvas.drawCircle(c, 4, Paint()..color = AppColors.accentGold);
  }

  @override
  bool shouldRepaint(_JasmineArchPainter old) => old.night != night;
}
