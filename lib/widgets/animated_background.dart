import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'fun_motion.dart';
import 'zellij_pattern.dart';

/// Full-screen ground: brand gradient plus a soft eight-point star field.
///
/// Kept quiet so foreground cards and buttons stay the focus.
class AnimatedBackground extends StatelessWidget {
  const AnimatedBackground({
    super.key,
    required this.child,
    this.gradient,
    this.patternOpacity,
    this.showSprigs = true,
  });

  final Widget child;
  final Gradient? gradient;
  final double? patternOpacity;
  final bool showSprigs;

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
              beginScale: 1.02,
              child: ZellijPattern(
                primaryColor:
                    night ? AppColors.zelligeSecondary : AppColors.patternLight,
                secondaryColor:
                    night ? AppColors.primary : AppColors.outlineStrong,
                opacity: patternOpacity ?? (night ? 0.22 : 0.30),
                tileSize: night ? 86 : 68,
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
                        .withValues(alpha: night ? 0.16 : 0.02),
                    AppColors.transparent,
                    AppColors.transparent,
                    AppColors.primaryDeep
                        .withValues(alpha: night ? 0.10 : 0.02),
                  ],
                  stops: const [0.0, 0.3, 0.7, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _JasmineArchPainter(
                  night: night,
                  showSprigs: showSprigs,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// A faint Tunisian arch and two small jasmine sprigs in opposite corners.
class _JasmineArchPainter extends CustomPainter {
  const _JasmineArchPainter({required this.night, this.showSprigs = true});
  final bool night;
  final bool showSprigs;

  @override
  void paint(Canvas canvas, Size size) {
    final archPaint = Paint()
      ..color = (night ? AppColors.accentGold : AppColors.primary)
          .withValues(alpha: night ? 0.12 : 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final arch = Path()
      ..moveTo(size.width - 104, 132)
      ..lineTo(size.width - 104, 68)
      ..arcToPoint(Offset(size.width - 16, 68),
          radius: const Radius.elliptical(44, 40))
      ..lineTo(size.width - 16, 132);
    canvas.drawPath(arch, archPaint);
    if (showSprigs) {
      _sprig(canvas, const Offset(24, 30), night);
      _sprig(canvas, Offset(size.width - 26, size.height - 34), night);
    }
  }

  void _sprig(Canvas canvas, Offset c, bool night) {
    final leaf = Paint()
      ..color = AppColors.jasmineLeaf.withValues(alpha: night ? 0.42 : 0.22);
    for (final a in [-0.7, 0.0, 0.7]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      canvas.drawOval(const Rect.fromLTWH(3, -4, 20, 8), leaf);
      canvas.restore();
    }
    final petal = Paint()
      ..color = AppColors.jasmine.withValues(alpha: night ? 0.85 : 0.7);
    for (var i = 0; i < 5; i++) {
      final a = i * 1.2566;
      canvas.drawCircle(
          c + Offset(7 * math.cos(a), 7 * math.sin(a)), 5.5, petal);
    }
    canvas.drawCircle(c, 3, Paint()..color = AppColors.accentGold);
  }

  @override
  bool shouldRepaint(_JasmineArchPainter old) =>
      old.night != night || old.showSprigs != showSprigs;
}
