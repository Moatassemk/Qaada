import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/animations.dart';

/// Animated hero badge for home screen centerpiece.
/// Features breathing scale, subtle rotation, and pulsing glow.
/// Respects reduce motion accessibility setting.
class HeroBadge extends StatefulWidget {
  const HeroBadge({
    super.key,
    this.size = 120,
    this.animationDelay = Duration.zero,
  });

  final double size;
  final Duration animationDelay;

  @override
  State<HeroBadge> createState() => _HeroBadgeState();
}

class _HeroBadgeState extends State<HeroBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _rotation;
  late final Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _scale = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _rotation = Tween<double>(begin: -0.02, end: 0.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _glow = Tween<double>(begin: 0.3, end: 0.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // Handle animation delay
    if (widget.animationDelay > Duration.zero) {
      _controller.stop();
      Future.delayed(widget.animationDelay, () {
        if (mounted) _controller.repeat(reverse: true);
      });
    }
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
        final scale = reduceMotion ? 1.0 : _scale.value;
        final rotation = reduceMotion ? 0.0 : _rotation.value;
        final glow = reduceMotion ? 0.4 : _glow.value;

        return Transform.scale(
          scale: scale,
          child: Transform.rotate(
            angle: rotation,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppGradients.gold,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: glow),
                    blurRadius: 40 * glow,
                    spreadRadius: 4 * glow,
                  ),
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: glow * 0.5),
                    blurRadius: 80 * glow,
                    spreadRadius: -10,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(Icons.groups_rounded, size: 68, color: AppColors.deepBlue),
              ),
            ),
          ),
        );
      },
    );
  }
}