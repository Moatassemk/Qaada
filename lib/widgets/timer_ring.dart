import 'package:flutter/material.dart';

import '../theme.dart';
import 'fun_motion.dart';
import 'pulsing_timer.dart';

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
    final reduce = qaadaReduceMotion(context);

    return Semantics(
      label: 'باقي $secondsLeft ثانية',
      liveRegion: secondsLeft == 10 || secondsLeft == 5,
      child: ExcludeSemantics(
        child: PulsingTimer(
          active: isCritical,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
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
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: progress, end: progress),
                  duration: reduce ? Duration.zero : AppDurations.short,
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
                SizedBox(
                  width: size * 0.7,
                  height: size * 0.7,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: QaadaPhaseSwitcher(
                      duration: AppMotion.fast,
                      slide: const Offset(0, 5),
                      child: Text(
                        '$secondsLeft',
                        key: ValueKey<int>(secondsLeft),
                        style: AppType.tally.copyWith(
                          fontSize: size * 0.35,
                          color: color,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
