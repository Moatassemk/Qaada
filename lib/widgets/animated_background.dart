import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/animations.dart';
import 'zellij_pattern.dart';

/// Animated background with subtle breathing gradient and zellij pattern.
/// Respects reduce motion accessibility setting.
class AnimatedBackground extends StatefulWidget {
  const AnimatedBackground({
    super.key,
    required this.child,
    this.gradient,
    this.cycleDuration = const Duration(seconds: 8),
  });

  final Widget child;
  final Gradient? gradient;
  final Duration cycleDuration;

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _shift;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.cycleDuration)
      ..repeat(reverse: true);
    _shift = Tween<double>(begin: -0.02, end: 0.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = context.reduceMotion;
    return AnimatedBuilder(
      animation: reduceMotion ? kAlwaysDismissedAnimation : _controller,
      builder: (context, _) {
        final shift = reduceMotion ? 0.0 : _shift.value;
        return Container(
          decoration: BoxDecoration(
            gradient: widget.gradient ?? AppGradients.primary,
          ),
          child: Stack(
            children: [
              // Subtle zellij pattern with horizontal drift
              Positioned.fill(
                child: Transform.translate(
                  offset: Offset(shift * MediaQuery.of(context).size.width, 0),
                  child: const ZellijPattern(opacity: 0.04),
                ),
              ),
              // Vignette for depth
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.08),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.06),
                      ],
                      stops: const [0.0, 0.3, 0.7, 1.0],
                    ),
                  ),
                ),
              ),
              widget.child,
            ],
          ),
        );
      },
    );
  }
}