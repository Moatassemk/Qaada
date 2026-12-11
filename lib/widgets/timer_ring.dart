import 'package:flutter/material.dart';

import '../theme.dart';

class TimerRing extends StatelessWidget {
  final int secondsLeft;
  final int totalSeconds;
  final double size;
  final double strokeWidth;

  const TimerRing({
    super.key,
    required this.secondsLeft,
    required this.totalSeconds,
    this.size = 72,
    this.strokeWidth = 6,
  });

  @override
  Widget build(BuildContext context) {
    final progress =
        totalSeconds > 0 ? (secondsLeft / totalSeconds).clamp(0.0, 1.0) : 0.0;
    final isCritical = secondsLeft <= 10;
    final color = isCritical ? AppColors.danger : AppColors.primary;
    final bgColor = color.withValues(alpha: 0.15);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background ring
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: strokeWidth,
              color: bgColor,
              backgroundColor: AppColors.transparent,
            ),
          ),
          // Progress ring with animation
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: progress, end: progress),
            duration: context.reduceMotion ? Duration.zero : AppDurations.short,
            curve: AppCurves.standard,
            builder: (context, value, _) => SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: strokeWidth,
                color: color,
                backgroundColor: AppColors.transparent,
              ),
            ),
          ),
          // Time text
          SizedBox(
            width: size * 0.7,
            height: size * 0.7,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$secondsLeft',
                style: AppType.tally.copyWith(
                  fontSize: size * 0.35,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
