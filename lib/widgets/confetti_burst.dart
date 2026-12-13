import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme.dart';

class ConfettiBurst extends StatefulWidget {
  final bool trigger;
  final VoidCallback? onComplete;
  final int particleCount;
  final Duration duration;

  /// Increment to replay even when [trigger] stays true.
  final int burstId;

  const ConfettiBurst({
    super.key,
    required this.trigger,
    this.onComplete,
    this.particleCount = 50,
    this.duration = AppMotion.confetti,
    this.burstId = 0,
  });

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant ConfettiBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger &&
        (!_hasTriggered ||
            !oldWidget.trigger ||
            widget.burstId != oldWidget.burstId)) {
      _hasTriggered = false;
      _controller.reset();
      _syncMotion();
    }
  }

  void _syncMotion() {
    if (!widget.trigger) return;
    if (context.reduceMotion) {
      _hasTriggered = true;
      _controller.stop();
      _controller.value = 0.35;
      return;
    }
    if (_hasTriggered) return;
    _hasTriggered = true;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasTriggered) return const SizedBox.shrink();
    if (MediaQuery.disableAnimationsOf(context) || context.reduceMotion) {
      return RepaintBoundary(
        child: ExcludeSemantics(
          child: CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(
              progress: 0.35,
              particles: _particles,
            ),
          ),
        ),
      );
    }

    return RepaintBoundary(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(
              progress: _controller.value,
              particles: _particles,
            ),
          ),
        ),
      ),
    );
  }
}

class _Particle {
  final double startX;
  final double startY;
  final double sway;
  final double phase;
  final double rotation;
  final double rotationSpeed;
  final Color color;
  final double size;
  final Shape shape;

  _Particle({
    required this.startX,
    required this.startY,
    required this.sway,
    required this.phase,
    required this.rotation,
    required this.rotationSpeed,
    required this.color,
    required this.size,
    required this.shape,
  });

  static _Particle random() {
    final rand = math.Random();
    return _Particle(
      startX: rand.nextDouble(),
      startY: rand.nextDouble() * 0.35,
      sway: 8 + rand.nextDouble() * 12,
      phase: rand.nextDouble() * 2 * math.pi,
      rotation: rand.nextDouble() * 2 * math.pi,
      rotationSpeed: (rand.nextDouble() - 0.5) * 4,
      color: [
        AppColors.accentGold,
        AppColors.primary,
        AppColors.success,
        AppColors.danger,
        AppColors.team4,
      ][rand.nextInt(5)],
      size: 8 + rand.nextDouble() * 8,
      shape: Shape.values[rand.nextInt(Shape.values.length)],
    );
  }

  Offset positionAt(double t, Size size) => Offset(
        startX * size.width + math.sin(t * 2 * math.pi + phase) * sway,
        -startY * size.height + t * (size.height * (1 + startY)),
      );
  double rotationAt(double t) => rotation + rotationSpeed * t;
}

enum Shape { circle, square, triangle }

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_Particle> particles;
  _ConfettiPainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final pos = p.positionAt(progress, size);
      if (pos.dy > size.height + p.size) continue;
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.rotationAt(progress));
      final paint = Paint()..color = p.color.withValues(alpha: 1 - progress);
      switch (p.shape) {
        case Shape.circle:
          canvas.drawCircle(Offset.zero, p.size / 2, paint);
        case Shape.square:
          canvas.drawRect(
              Rect.fromCenter(
                  center: Offset.zero, width: p.size, height: p.size),
              paint);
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
