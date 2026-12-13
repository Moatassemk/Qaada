import 'package:flutter/material.dart';

import '../theme.dart';

/// Floating score feedback such as “+1”, “−1” or “برافو!”.
class ScorePop extends StatefulWidget {
  const ScorePop({
    super.key,
    this.label = '+1',
    this.color = AppColors.success,
  });

  final String label;
  final Color color;

  @override
  State<ScorePop> createState() => _ScorePopState();
}

class _ScorePopState extends State<ScorePop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.scorePop,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0.35;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, child) {
          final value = _progress.value.clamp(0.0, 1.0);
          return Opacity(
            opacity: reduce ? 1 : 1 - value,
            child: Transform.translate(
              offset: Offset(0, -AppSpace.xl * value),
              child: Transform.scale(
                scale: reduce ? 1 : 0.82 + 0.28 * value,
                child: child,
              ),
            ),
          );
        },
        child: Text(
          widget.label,
          textAlign: TextAlign.center,
          style: AppType.title.copyWith(
            color: widget.color,
            shadows: [
              Shadow(
                color: AppColors.primaryDeep.withValues(alpha: 0.28),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
