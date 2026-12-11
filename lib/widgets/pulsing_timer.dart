import 'package:flutter/material.dart';

import '../design/motion.dart';

class PulsingTimer extends StatefulWidget {
  const PulsingTimer({
    super.key,
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  State<PulsingTimer> createState() => _PulsingTimerState();
}

class _PulsingTimerState extends State<PulsingTimer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.timerPulseCycle,
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(begin: 1, end: 1.08).chain(
        CurveTween(curve: AppMotion.timerPulseCurve),
      ),
      weight: 50,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.08, end: 1).chain(
        CurveTween(curve: AppMotion.timerPulseCurve),
      ),
      weight: 50,
    ),
  ]).animate(_controller);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant PulsingTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final shouldPulse =
        widget.active && !MediaQuery.disableAnimationsOf(context);
    if (shouldPulse && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldPulse && _controller.isAnimating) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canAnimate =
        widget.active && !MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: canAnimate
          ? AnimatedBuilder(
              animation: _scale,
              child: widget.child,
              builder: (context, child) =>
                  Transform.scale(scale: _scale.value, child: child),
            )
          : widget.child,
    );
  }
}
