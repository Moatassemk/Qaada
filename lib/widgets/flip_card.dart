import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../utils/animations.dart';

class FlipCard extends StatefulWidget {
  final Widget front;
  final Widget back;
  final Duration duration;
  final Curve curve;
  final bool initiallyFlipped;
  final VoidCallback? onFlipComplete;

  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    this.duration = AppMotion.medium,
    this.curve = AppMotion.cardSwapCurve,
    this.initiallyFlipped = false,
    this.onFlipComplete,
  });

  @override
  State<FlipCard> createState() => FlipCardState();
}

class FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  late bool _flipped;

  bool get isFlipped => _flipped;

  @override
  void initState() {
    super.initState();
    _flipped = widget.initiallyFlipped;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: _flipped ? 1.0 : 0.0,
    );
    _animation = CurvedAnimation(parent: _controller, curve: widget.curve);
  }

  void flip() {
    if (context.reduceMotion) {
      setState(() {
        _flipped = !_flipped;
        _controller.value = _flipped ? 1.0 : 0.0;
      });
      widget.onFlipComplete?.call();
      return;
    }

    if (_flipped) {
      _flipped = false;
      _controller.reverse().then((_) {
        if (mounted) widget.onFlipComplete?.call();
      });
    } else {
      _flipped = true;
      _controller.forward().then((_) {
        if (mounted) widget.onFlipComplete?.call();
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
    if (context.reduceMotion) {
      return _flipped ? widget.back : widget.front;
    }
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final val = _animation.value;
        final isFront = val < 0.5;
        final angle = isFront ? val * math.pi : (val - 1.0) * math.pi;
        final child = isFront ? widget.front : widget.back;

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle),
          child: child,
        );
      },
    );
  }
}
