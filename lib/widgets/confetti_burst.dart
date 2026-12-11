import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/animations.dart';

class ConfettiBurst extends StatefulWidget {
  final bool trigger;
  final VoidCallback? onComplete;
  final int particleCount;
  final Duration duration;

  const ConfettiBurst({
    super.key,
    required this.trigger,
    this.onComplete,
    this.particleCount = 50,
    this.duration = const Duration(milliseconds: 1200),
  });

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;
  bool _hasTriggered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _particles = List.generate(widget.particleCount, (_) => _Particle.random());
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
        if (mounted) setState(() => _hasTriggered = false);
      }
    });
    if (widget.trigger) {
      _hasTriggered = true;
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant ConfettiBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !_hasTriggered && !oldWidget.trigger) {
      _hasTriggered = true;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion || !_hasTriggered) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        size: Size.infinite,
        painter: _ConfettiPainter(
          progress: _controller.value,
          particles: _particles,
        ),
      ),
    );
  }
}

class _Particle {
  final Offset start;
  final Offset velocity;
  final double rotation;
  final double rotationSpeed;
  final Color color;
  final double size;
  final Shape shape;

  _Particle({
    required this.start,
    required this.velocity,
    required this.rotation,
    required this.rotationSpeed,
    required this.color,
    required this.size,
    required this.shape,
  });

  static _Particle random() {
    final rand = math.Random();
    final angle = rand.nextDouble() * 2 * math.pi;
    final speed = 300 + rand.nextDouble() * 400;
    return _Particle(
      start: Offset.zero,
      velocity: Offset(math.cos(angle) * speed, math.sin(angle) * speed - 200),
      rotation: rand.nextDouble() * 2 * math.pi,
      rotationSpeed: (rand.nextDouble() - 0.5) * 4,
      color: [AppColors.secondary, AppColors.primary, AppColors.success, AppColors.error, Colors.pink][rand.nextInt(5)],
      size: 8 + rand.nextDouble() * 8,
      shape: Shape.values[rand.nextInt(Shape.values.length)],
    );
  }

  Offset positionAt(double t) => start + velocity * t + Offset(0, 400 * t * t);
  double rotationAt(double t) => rotation + rotationSpeed * t;
}

enum Shape { circle, square, triangle }

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_Particle> particles;
  _ConfettiPainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (final p in particles) {
      final pos = center + p.positionAt(progress);
      if (pos.dy > size.height + 50) continue;
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.rotationAt(progress));
      final paint = Paint()..color = p.color.withValues(alpha: 1 - progress);
      switch (p.shape) {
        case Shape.circle:
          canvas.drawCircle(Offset.zero, p.size / 2, paint);
        case Shape.square:
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size), paint);
        case Shape.triangle:
          final path = Path()
            ..moveTo(0, -p.size / 2)
            ..lineTo(-p.size / 2, p.size / 2)
            ..lineTo(p.size / 2, p.size / 2)
            ..close();
          canvas.drawPath(path, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}
