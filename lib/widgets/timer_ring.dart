import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/animations.dart';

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
    final progress = totalSeconds > 0 ? (secondsLeft / totalSeconds).clamp(0.0, 1.0) : 0.0;
    final isCritical = secondsLeft <= 10;
    final color = isCritical ? AppColors.error : AppColors.primary;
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
              backgroundColor: Colors.transparent,
            ),
          ),
          // Progress ring with animation
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: progress, end: progress),
            duration: context.reduceMotion ? Duration.zero : AppMotion.fast,
            curve: AppMotion.decelerated,
            builder: (context, value, _) => SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: strokeWidth,
                color: color,
                backgroundColor: Colors.transparent,
              ),
            ),
          ),
          // Time text
          Text(
            '$secondsLeft',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: size * 0.35,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          // Pulse when critical
          if (isCritical)
            _PulseRing(size: size, color: color),
        ],
      ),
    );
  }
}

class _PulseRing extends StatefulWidget {
  final double size;
  final Color color;
  const _PulseRing({required this.size, required this.color});

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        size: Size(widget.size + 20, widget.size + 20),
        painter: _PulsePainter(
          progress: _controller.value,
          color: widget.color,
          baseRadius: widget.size / 2,
        ),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  final double progress;
  final Color color;
  final double baseRadius;
  _PulsePainter({required this.progress, required this.color, required this.baseRadius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: (1 - progress) * 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final radius = baseRadius + progress * 15;
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), radius, paint);
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.progress != progress || old.color != color;
}
