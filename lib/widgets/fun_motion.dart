import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/app_colors.dart';
import '../design/app_tokens.dart';
import '../design/app_type.dart';
import '../design/brand/qaada_logo.dart';
import '../design/motion.dart';
import '../utils/feedback.dart';

/// Shared “fun phases” motion system for Qaada.
///
/// Screens should compose these primitives instead of inventing one-off
/// controllers. Every widget here has a reduced-motion equivalent: state,
/// text, icons and colour still communicate the result, while travelling,
/// pulsing and looping motion stops.
bool qaadaReduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// Tactile press feedback that wraps an existing button/tile without
/// stealing its gesture, semantics or focus behaviour.
class QaadaPressable extends StatefulWidget {
  const QaadaPressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.haptic = false,
    this.pressedScale = 0.965,
    this.tilt = true,
  });

  final Widget child;
  final bool enabled;
  final bool haptic;
  final double pressedScale;
  final bool tilt;

  @override
  State<QaadaPressable> createState() => _QaadaPressableState();
}

class _QaadaPressableState extends State<QaadaPressable> {
  final GlobalKey _key = GlobalKey();
  bool _pressed = false;
  Offset _tilt = Offset.zero;

  void _down(PointerDownEvent event) {
    if (!widget.enabled) return;
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    var tilt = Offset.zero;
    if (box != null && box.hasSize && widget.tilt) {
      final size = box.size;
      tilt = Offset(
        ((event.localPosition.dx / size.width) - 0.5).clamp(-0.5, 0.5),
        ((event.localPosition.dy / size.height) - 0.5).clamp(-0.5, 0.5),
      );
    }
    setState(() {
      _pressed = true;
      _tilt = tilt;
    });
    if (widget.haptic) playHaptic(HapticFeedback.selectionClick);
  }

  void _up([PointerEvent? _]) {
    if (!_pressed) return;
    setState(() {
      _pressed = false;
      _tilt = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduce = qaadaReduceMotion(context);
    final active = widget.enabled && _pressed && !reduce;
    return Listener(
      key: _key,
      behavior: HitTestBehavior.translucent,
      onPointerDown: _down,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: AnimatedScale(
        scale: active ? widget.pressedScale : 1,
        duration: reduce ? Duration.zero : AppMotion.press,
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : AppMotion.press,
          curve: Curves.easeOut,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateX(active ? -_tilt.dy * 0.055 : 0)
            ..rotateY(active ? _tilt.dx * 0.055 : 0)
            ..translateByDouble(0, active ? 2 : 0, 0, 1),
          transformAlignment: Alignment.center,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Finite staggered entrance. The index is capped so long lists never keep
/// the last rows waiting, and no timer/controller is allocated per row.
class QaadaEntrance extends StatelessWidget {
  const QaadaEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.delay,
    this.duration = AppMotion.entrance,
    this.offset = const Offset(0, 18),
    this.beginScale = 0.965,
    this.beginRotation = 0,
    this.curve = Curves.easeOutCubic,
  });

  final Widget child;
  final int index;
  final Duration? delay;
  final Duration duration;
  final Offset offset;
  final double beginScale;
  final double beginRotation;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    if (qaadaReduceMotion(context)) return child;
    final cappedIndex = index.clamp(0, 8);
    final effectiveDelay = delay ?? AppMotion.stagger * cappedIndex;
    final total = effectiveDelay + duration;
    final start = total.inMicroseconds == 0
        ? 0.0
        : effectiveDelay.inMicroseconds / total.inMicroseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: curve),
      child: child,
      builder: (context, value, child) {
        final eased = value.clamp(0.0, 1.0);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset.lerp(offset, Offset.zero, eased)!,
            child: Transform.rotate(
              angle: beginRotation * (1 - eased),
              child: Transform.scale(
                scale: beginScale + (1 - beginScale) * eased,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Keyed phase/content transition used for cards, turns, answers and
/// online phases. Give the child a stable [ValueKey] for the phase.
class QaadaPhaseSwitcher extends StatelessWidget {
  const QaadaPhaseSwitcher({
    super.key,
    required this.child,
    this.duration = AppMotion.phase,
    this.slide = const Offset(0, 14),
    this.alignment = Alignment.center,
  });

  final Widget child;
  final Duration duration;
  final Offset slide;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final reduce = qaadaReduceMotion(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: alignment,
        children: [
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final value = animation.value.clamp(0.0, 1.0);
          return Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset.lerp(slide, Offset.zero, value)!,
              child: Transform.scale(
                scale: 0.97 + 0.03 * value,
                child: child,
              ),
            ),
          );
        },
      ),
      child: child,
    );
  }
}

/// Wrong-answer / validation shake. Increment [trigger] to replay it.
class QaadaShake extends StatefulWidget {
  const QaadaShake({
    super.key,
    required this.trigger,
    required this.child,
    this.distance = 9,
  });

  final int trigger;
  final Widget child;
  final double distance;

  @override
  State<QaadaShake> createState() => _QaadaShakeState();
}

class _QaadaShakeState extends State<QaadaShake> {
  int _serial = 0;

  @override
  void didUpdateWidget(covariant QaadaShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) _serial++;
  }

  @override
  Widget build(BuildContext context) {
    if (_serial == 0 || qaadaReduceMotion(context)) return widget.child;
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(_serial),
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.shake,
      child: widget.child,
      builder: (context, value, child) => Transform.translate(
        offset: Offset(
          math.sin(value * math.pi * 4) * (1 - value) * widget.distance,
          0,
        ),
        child: child,
      ),
    );
  }
}

/// Gentle looping pulse for timers, waiting states and streaks.
class QaadaPulse extends StatefulWidget {
  const QaadaPulse({
    super.key,
    required this.child,
    this.active = true,
    this.maxScale = 1.045,
    this.duration = AppMotion.timerPulseCycle,
  });

  final Widget child;
  final bool active;
  final double maxScale;
  final Duration duration;

  @override
  State<QaadaPulse> createState() => _QaadaPulseState();
}

class _QaadaPulseState extends State<QaadaPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  void _sync() {
    final shouldRun = widget.active && !qaadaReduceMotion(context);
    if (shouldRun && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!shouldRun && _controller.isAnimating) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant QaadaPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active || qaadaReduceMotion(context)) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final wave = Curves.easeInOut.transform(_controller.value);
          return Transform.scale(
            scale: 1 + (widget.maxScale - 1) * wave,
            child: child,
          );
        },
      ),
    );
  }
}

/// Score/result number that counts to its new value. Semantics always expose
/// the final value, never an intermediate animation frame.
class QaadaCountUp extends StatelessWidget {
  const QaadaCountUp({
    super.key,
    required this.value,
    required this.style,
    this.fromZero = false,
    this.signed = false,
    this.semanticLabel,
  });

  final int value;
  final TextStyle style;
  final bool fromZero;
  final bool signed;
  final String? semanticLabel;

  String _format(int number) {
    if (!signed) return '$number';
    if (number > 0) return '+$number';
    return '$number';
  }

  @override
  Widget build(BuildContext context) {
    final reduce = qaadaReduceMotion(context);
    return Semantics(
      label: semanticLabel ?? _format(value),
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<int>(
          tween: IntTween(begin: fromZero ? 0 : value, end: value),
          duration: reduce ? Duration.zero : AppMotion.turnEndCountUp,
          curve: Curves.easeOutCubic,
          builder: (context, animated, _) => Text(
            _format(animated),
            textAlign: TextAlign.center,
            style: style,
          ),
        ),
      ),
    );
  }
}

/// Small deterministic star burst for correct answers and milestones.
/// Increment [trigger] to replay. Reduced motion shows a brief static burst.
class QaadaSparkleBurst extends StatefulWidget {
  const QaadaSparkleBurst({
    super.key,
    required this.trigger,
    this.color = AppColors.accentGold,
    this.size = 120,
  });

  final int trigger;
  final Color color;
  final double size;

  @override
  State<QaadaSparkleBurst> createState() => _QaadaSparkleBurstState();
}

class _QaadaSparkleBurstState extends State<QaadaSparkleBurst> {
  bool _visible = false;
  Timer? _hideTimer;

  @override
  void didUpdateWidget(covariant QaadaSparkleBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      _show();
    }
  }

  void _show() {
    _hideTimer?.cancel();
    setState(() => _visible = true);
    _hideTimer = Timer(AppMotion.sparkle, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final reduce = qaadaReduceMotion(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: widget.size,
          child: reduce
              ? CustomPaint(
                  painter: _SparklePainter(
                    progress: 0.45,
                    color: widget.color,
                  ),
                )
              : TweenAnimationBuilder<double>(
                  key: ValueKey<int>(widget.trigger),
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: AppMotion.sparkle,
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => CustomPaint(
                    painter: _SparklePainter(
                      progress: value,
                      color: widget.color,
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final maxRadius = size.shortestSide * 0.46;
    for (var i = 0; i < 14; i++) {
      final angle = i * math.pi * 2 / 14 + 0.22;
      final distance = maxRadius * (0.25 + 0.75 * progress);
      final point =
          centre + Offset(math.cos(angle), math.sin(angle)) * distance;
      final starSize = (i.isEven ? 7.0 : 5.0) * (1 - progress * 0.35);
      final paint = Paint()
        ..color = (i % 3 == 0 ? AppColors.primary : color)
            .withValues(alpha: (1 - progress).clamp(0.0, 1.0));
      final path = Path()
        ..moveTo(point.dx, point.dy - starSize)
        ..lineTo(point.dx + starSize * 0.28, point.dy - starSize * 0.28)
        ..lineTo(point.dx + starSize, point.dy)
        ..lineTo(point.dx + starSize * 0.28, point.dy + starSize * 0.28)
        ..lineTo(point.dx, point.dy + starSize)
        ..lineTo(point.dx - starSize * 0.28, point.dy + starSize * 0.28)
        ..lineTo(point.dx - starSize, point.dy)
        ..lineTo(point.dx - starSize * 0.28, point.dy - starSize * 0.28)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

enum QaadaChechiaCompanionMood {
  idle,
  cheer,
  shh,
  thinking,
  worried,
  celebrate,
}

/// Small living chechia for headers, waiting/empty states and results.
/// It is deliberately lighter than the hero [InteractiveQaadaChechia]:
/// one idle controller, optional tap phrases, and mood reactions driven by
/// [reactionTrigger].
class QaadaChechiaCompanion extends StatefulWidget {
  const QaadaChechiaCompanion({
    super.key,
    this.size = 56,
    this.mood = QaadaChechiaCompanionMood.idle,
    this.phrase,
    this.phrases = const [],
    this.showPhrase = false,
    this.reactionTrigger = 0,
    this.onTap,
    this.semanticLabel = 'الشاشية متاع قعدة',
  });

  final double size;
  final QaadaChechiaCompanionMood mood;
  final String? phrase;
  final List<String> phrases;
  final bool showPhrase;
  final int reactionTrigger;
  final VoidCallback? onTap;
  final String semanticLabel;

  @override
  State<QaadaChechiaCompanion> createState() => _QaadaChechiaCompanionState();
}

class _QaadaChechiaCompanionState extends State<QaadaChechiaCompanion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: AppMotion.companionIdle,
  );
  Timer? _phraseTimer;
  String? _tapPhrase;
  int _phraseIndex = 0;
  int _reactionSerial = 0;

  bool get _interactive => widget.onTap != null || widget.phrases.isNotEmpty;

  void _syncIdle() {
    final reduce = qaadaReduceMotion(context);
    if (reduce) {
      _idle
        ..stop()
        ..value = 0.5;
    } else if (!_idle.isAnimating) {
      _idle.repeat(reverse: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncIdle();
  }

  @override
  void didUpdateWidget(covariant QaadaChechiaCompanion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reactionTrigger != oldWidget.reactionTrigger) {
      _reactionSerial++;
    }
  }

  @override
  void dispose() {
    _phraseTimer?.cancel();
    _idle.dispose();
    super.dispose();
  }

  void _tap() {
    playHaptic(HapticFeedback.selectionClick);
    setState(() => _reactionSerial++);
    if (widget.phrases.isNotEmpty) {
      final phrase = widget.phrases[_phraseIndex % widget.phrases.length];
      _phraseIndex++;
      _phraseTimer?.cancel();
      setState(() => _tapPhrase = phrase);
      _phraseTimer = Timer(const Duration(milliseconds: 1900), () {
        if (mounted) setState(() => _tapPhrase = null);
      });
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = qaadaReduceMotion(context);
    final phrase = _tapPhrase ?? widget.phrase;
    final phraseHeight = widget.showPhrase ? 40.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4) : 0.0;
    final hitSize = math.max(widget.size, 48.0);

    Widget companion = SizedBox(
      width: hitSize,
      height: math.max(widget.size + phraseHeight, 48.0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          if (widget.showPhrase)
            Positioned(
              top: 0,
              left: -70,
              right: -70,
              height: phraseHeight,
              child: QaadaPhaseSwitcher(
                duration: AppMotion.fast,
                slide: const Offset(0, 6),
                child: phrase == null
                    ? const SizedBox.shrink(key: ValueKey('no-phrase'))
                    : Center(
                        key: ValueKey<String>(phrase),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 220),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceRaised,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(
                              color: AppColors.accentGold,
                              width: 1.3,
                            ),
                            boxShadow: AppElevation.level1,
                          ),
                          child: Text(
                            phrase,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppType.label.copyWith(
                              color: AppColors.primaryDeep,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          Positioned(
            top: phraseHeight,
            child: AnimatedBuilder(
              animation: _idle,
              builder: (context, _) {
                final wave = reduce ? 0.0 : math.sin(_idle.value * math.pi);
                final blink = reduce || _idle.value < 0.82
                    ? 0.0
                    : math.sin((_idle.value - 0.82) / 0.18 * math.pi);
                final (excitement, eyeOffset, rotation, shh) =
                    switch (widget.mood) {
                  QaadaChechiaCompanionMood.idle => (
                      0.0,
                      Offset.zero,
                      wave * 0.012,
                      false,
                    ),
                  QaadaChechiaCompanionMood.cheer => (
                      0.85,
                      const Offset(0, -3),
                      -0.025,
                      false,
                    ),
                  QaadaChechiaCompanionMood.shh => (
                      0.45,
                      const Offset(0, 1),
                      0.02,
                      true,
                    ),
                  QaadaChechiaCompanionMood.thinking => (
                      0.18,
                      const Offset(5, -4),
                      -0.035,
                      false,
                    ),
                  QaadaChechiaCompanionMood.worried => (
                      0.28,
                      const Offset(-4, 2),
                      wave * 0.035,
                      false,
                    ),
                  QaadaChechiaCompanionMood.celebrate => (
                      1.0,
                      const Offset(0, -4),
                      -0.04,
                      false,
                    ),
                };
                Widget mark = Transform.translate(
                  offset: Offset(0, -wave * math.min(4, widget.size * 0.035)),
                  child: Transform.rotate(
                    angle: rotation,
                    child: QaadaLogoMark(
                      size: widget.size,
                      blinkAmount: blink,
                      eyeOffset: eyeOffset,
                      tasselSway: reduce
                          ? 0
                          : math.sin(_idle.value * math.pi * 2) * 0.05,
                      excitement: excitement,
                      shh: shh,
                    ),
                  ),
                );
                if (_reactionSerial > 0 && !reduce) {
                  mark = TweenAnimationBuilder<double>(
                    key: ValueKey<int>(_reactionSerial),
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 620),
                    curve: Curves.easeOutCubic,
                    child: mark,
                    builder: (context, value, child) {
                      final pulse = math.sin(value * math.pi);
                      return Transform.translate(
                        offset: Offset(0, -pulse * widget.size * 0.10),
                        child: Transform.scale(
                          scale: 1 + pulse * 0.06,
                          child: child,
                        ),
                      );
                    },
                  );
                }
                return mark;
              },
            ),
          ),
        ],
      ),
    );

    companion = ExcludeSemantics(child: companion);
    if (_interactive) {
      companion = Semantics(
        container: true,
        button: true,
        label: widget.semanticLabel,
        hint: 'اضغط عليها باش تتفاعل',
        onTap: _tap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _tap,
          child: companion,
        ),
      );
    } else {
      companion = Semantics(
        image: true,
        label: widget.semanticLabel,
        child: companion,
      );
    }
    return companion;
  }
}

/// 3–2–1 phase with a thinking/worried companion. The number itself is the
/// accessible content; motion only reinforces it.
class QaadaCountdownPhase extends StatelessWidget {
  const QaadaCountdownPhase({
    super.key,
    required this.value,
    this.label = 'استعدّو',
    this.color = AppColors.primary,
  });

  final Object value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: '$label $value',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QaadaChechiaCompanion(
              size: 76,
              mood: value.toString() == '1'
                  ? QaadaChechiaCompanionMood.worried
                  : QaadaChechiaCompanionMood.thinking,
              phrases: const ['ركّز…', 'قريب نبداو!', 'حضّر روحك!'],
              showPhrase: true,
              phrase: value.toString() == '1' ? 'يلا توّة!' : null,
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppType.title.copyWith(color: AppColors.onSurface),
            ),
            QaadaPhaseSwitcher(
              duration: AppMotion.countdownScale,
              slide: const Offset(0, 10),
              child: Text(
                '$value',
                key: ValueKey<Object>(value),
                textAlign: TextAlign.center,
                style: AppType.countdown.copyWith(
                  color: color,
                  shadows: [
                    Shadow(
                      color: color.withValues(alpha: 0.28),
                      blurRadius: 28,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Turn / phase banner that slides and pops when its text changes.
class QaadaTurnBanner extends StatelessWidget {
  const QaadaTurnBanner({
    super.key,
    required this.text,
    this.icon,
    this.color = AppColors.primary,
    this.foreground = AppColors.onPrimary,
  });

  final String text;
  final IconData? icon;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return QaadaPhaseSwitcher(
      duration: AppMotion.phase,
      slide: const Offset(0, -10),
      child: Container(
        key: ValueKey<String>(text),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpace.lg,
          vertical: AppSpace.sm,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: AppElevation.level1,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: foreground, size: AppIconSize.sm),
              const SizedBox(width: AppSpace.sm),
            ],
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.label.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Moving highlight for daily cards and loading placeholders.
class QaadaShimmer extends StatefulWidget {
  const QaadaShimmer({
    super.key,
    required this.child,
    this.active = true,
  });

  final Widget child;
  final bool active;

  @override
  State<QaadaShimmer> createState() => _QaadaShimmerState();
}

class _QaadaShimmerState extends State<QaadaShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );

  void _sync() {
    final shouldRun = widget.active && !qaadaReduceMotion(context);
    if (shouldRun && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldRun && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant QaadaShimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active || qaadaReduceMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final shift = -1.2 + _controller.value * 2.4;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(shift - 0.7, 0),
            end: Alignment(shift + 0.7, 0),
            colors: [
              AppColors.transparent,
              AppColors.accentGold.withValues(alpha: 0.20),
              AppColors.transparent,
            ],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

/// Animated progress with optional urgency pulse. The numeric timer remains
/// available separately in the screens that use this.
class QaadaAnimatedProgress extends StatelessWidget {
  const QaadaAnimatedProgress({
    super.key,
    required this.value,
    required this.color,
    this.backgroundColor,
    this.minHeight = 8,
    this.urgent = false,
  });

  final double value;
  final Color color;
  final Color? backgroundColor;
  final double minHeight;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final reduce = qaadaReduceMotion(context);
    Widget bar = TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: value, end: value.clamp(0.0, 1.0)),
      duration: reduce ? Duration.zero : AppMotion.short,
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: LinearProgressIndicator(
          value: animated,
          minHeight: minHeight,
          color: color,
          backgroundColor: backgroundColor ?? color.withValues(alpha: 0.16),
        ),
      ),
    );
    if (urgent) {
      bar = QaadaPulse(active: true, maxScale: 1.018, child: bar);
    }
    return bar;
  }
}

/// Flame streak badge; count changes pop, and a live streak gently pulses.
class QaadaStreakBadge extends StatelessWidget {
  const QaadaStreakBadge({
    super.key,
    required this.streak,
    this.label = 'أيام',
  });

  final int streak;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'سلسلة $streak $label',
      child: ExcludeSemantics(
        child: QaadaPulse(
          active: streak > 0,
          maxScale: 1.035,
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.accentGold.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: AppColors.accentGold, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  color:
                      streak > 0 ? AppColors.danger : AppColors.outlineStrong,
                  size: 20,
                ),
                const SizedBox(width: AppSpace.xs),
                QaadaPhaseSwitcher(
                  duration: AppMotion.fast,
                  slide: const Offset(0, 6),
                  child: Text(
                    '$streak $label',
                    key: ValueKey<int>(streak),
                    style: AppType.label.copyWith(
                      color: AppColors.primaryDeep,
                      fontWeight: FontWeight.w900,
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

/// Selected-state pop for chips, mode tiles, packs and answer options.
class QaadaSelectionPop extends StatelessWidget {
  const QaadaSelectionPop({
    super.key,
    required this.selected,
    required this.child,
    this.enabled = true,
    this.haptic = true,
  });

  final bool selected;
  final Widget child;
  final bool enabled;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final reduce = qaadaReduceMotion(context);
    return QaadaPressable(
      enabled: enabled,
      haptic: haptic,
      child: AnimatedScale(
        scale: selected && !reduce ? 1.028 : 1,
        duration: reduce ? Duration.zero : AppMotion.fast,
        curve: Curves.easeOutBack,
        child: child,
      ),
    );
  }
}

/// Secret/reveal card flip. Only the visible face is exposed semantically
/// after the transition; the parent still controls when revealing is safe.
class QaadaRevealCard extends StatelessWidget {
  const QaadaRevealCard({
    super.key,
    required this.revealed,
    required this.front,
    required this.back,
  });

  final bool revealed;
  final Widget front;
  final Widget back;

  @override
  Widget build(BuildContext context) {
    final reduce = qaadaReduceMotion(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : AppMotion.cardSwap,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: [
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final value = animation.value.clamp(0.0, 1.0);
          final angle = (1 - value) * math.pi / 2;
          return Opacity(
            opacity: value,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(angle),
              child: child,
            ),
          );
        },
      ),
      child: KeyedSubtree(
        key: ValueKey<bool>(revealed),
        child: revealed ? back : front,
      ),
    );
  }
}

/// Friendly empty / waiting / error state with a companion.
class QaadaStateCard extends StatelessWidget {
  const QaadaStateCard({
    super.key,
    required this.title,
    required this.message,
    this.mood = QaadaChechiaCompanionMood.idle,
    this.phrase,
    this.action,
    this.loading = false,
  });

  final String title;
  final String message;
  final QaadaChechiaCompanionMood mood;
  final String? phrase;
  final Widget? action;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return QaadaEntrance(
      child: Container(
        width: double.infinity,
        padding: AppSpace.card,
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.accentGold, width: 1.2),
          boxShadow: AppElevation.level1,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QaadaChechiaCompanion(
              size: 82,
              mood: mood,
              phrase: phrase,
              phrases: const ['أنا معاك!', 'شنوة نعملو توّة؟', 'يلا نكمّلو!'],
              showPhrase: true,
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppType.title.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppType.bodySmall.copyWith(
                color: AppColors.onSurfaceMuted,
              ),
            ),
            if (loading) ...[
              const SizedBox(height: AppSpace.md),
              const QaadaLoadingDots(),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpace.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Three bouncing zellij diamonds for loading/waiting. Reduced motion keeps
/// them visible and static.
class QaadaLoadingDots extends StatefulWidget {
  const QaadaLoadingDots({super.key, this.color = AppColors.accentGold});

  final Color color;

  @override
  State<QaadaLoadingDots> createState() => _QaadaLoadingDotsState();
}

class _QaadaLoadingDotsState extends State<QaadaLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  void _sync() {
    if (qaadaReduceMotion(context)) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'قاعد يحضّر',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 9),
                Transform.translate(
                  offset: Offset(
                    0,
                    qaadaReduceMotion(context)
                        ? 0
                        : -math.max(
                              0,
                              math.sin(
                                  (_controller.value - i * 0.16) * math.pi * 2),
                            ) *
                            5,
                  ),
                  child: Transform.rotate(
                    angle: math.pi / 4,
                    child: Container(
                      width: i == 1 ? 10 : 8,
                      height: i == 1 ? 10 : 8,
                      decoration: BoxDecoration(
                        color: i == 1
                            ? widget.color
                            : AppColors.primary.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog with Qaada fade/scale/slide entrance.
Future<T?> showQaadaDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final reduce = qaadaReduceMotion(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.scrim,
    transitionDuration: reduce ? Duration.zero : AppMotion.phase,
    pageBuilder: (context, animation, secondaryAnimation) => builder(context),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      if (reduce) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.045),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Bottom sheet with a Qaada entrance inside the platform sheet animation.
Future<T?> showQaadaBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  Color? backgroundColor,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: backgroundColor,
    builder: (context) => QaadaEntrance(
      offset: const Offset(0, 34),
      beginScale: 0.985,
      child: builder(context),
    ),
  );
}
