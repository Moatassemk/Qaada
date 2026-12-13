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
          child,
        ],
      ),
    );
  }
}
