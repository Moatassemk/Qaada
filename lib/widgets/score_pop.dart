import 'package:flutter/material.dart';

import '../theme.dart';

class ScorePop extends StatefulWidget {
  const ScorePop({super.key});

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
    curve: AppMotion.scorePopCurve,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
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
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, child) => Opacity(
        opacity: 1 - _progress.value,
        child: Transform.translate(
          offset: Offset(0, -AppSpace.xl * _progress.value),
          child: child,
        ),
      ),
      child: Text(
        '+1',
        textAlign: TextAlign.center,
        style: AppType.title.copyWith(color: AppColors.success),
      ),
    );
  }
}
