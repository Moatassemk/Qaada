import 'package:flutter/material.dart';

import '../theme.dart';
import 'zellij_pattern.dart';

class AnimatedBackground extends StatelessWidget {
  const AnimatedBackground({
    super.key,
    required this.child,
    this.gradient,
    this.patternOpacity = 0.16,
  });

  final Widget child;
  final Gradient? gradient;
  final double patternOpacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient ?? AppGradients.primary,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ZellijPattern(
              primaryColor: AppColors.primaryDeep,
              secondaryColor: AppColors.zelligeSecondary,
              opacity: patternOpacity,
              tileSize: 88,
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primaryDeep.withValues(alpha: 0.10),
                    AppColors.transparent,
                    AppColors.transparent,
                    AppColors.primaryDeep.withValues(alpha: 0.07),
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
