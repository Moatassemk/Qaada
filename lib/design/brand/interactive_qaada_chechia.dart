import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/feedback.dart';
import '../app_colors.dart';
import '../app_type.dart';
import 'brand_assets.dart';

/// Reaction states exposed for tests and design tooling.
enum QaadaChechiaMood { idle, cheer, spin, shh, fly }

/// The living Qaada chechia.
///
/// Idle motion is deliberately quiet: a slow breath/bob, a soft drift, an
/// occasional blink and a small tassel sway, wrapped in a gentle golden aura
/// with orbiting jasmine stars. On its own, a few times per minute, it hops
/// (cheer), twirls (spin) and takes off in a little flight around its spot
/// (fly). Taps, double-taps, long-presses and drags produce short, playful
/// reactions with rotating Tunisian phrases. Reduced motion keeps the
/// face/phrase changes but removes travelling motion.
class InteractiveQaadaChechia extends StatefulWidget {
  const InteractiveQaadaChechia({
    super.key,
    this.size = 208,
    this.showSpeech = true,
    this.enableDrag = true,
    this.semanticLabel = 'الشاشية متاع قعدة',
  });

  final double size;
  final bool showSpeech;
  final bool enableDrag;
  final String semanticLabel;

  @override
  State<InteractiveQaadaChechia> createState() =>
      _InteractiveQaadaChechiaState();
}

class _InteractiveQaadaChechiaState extends State<InteractiveQaadaChechia>
    with TickerProviderStateMixin {
  static const _tapPhrases = [
    'يلا نلعبو؟',
    'حضّر اللمّة!',
    'ما تقولهاش!',
    'شكون باش يربح؟',
    'قعدة ما تتعوّضش!',
    'أهلا بيك في الحومة!',
    'الياسمين فوّاح، يلا!',
    'شكون الذيب الليلة؟',
    'ضحكة وحدة ما تكفيش!',
  ];

  /// فازات تلقائية: قفزة، طيران، دورة، طيران.
  static const _autoCycle = [
    QaadaChechiaMood.cheer,
    QaadaChechiaMood.fly,
    QaadaChechiaMood.spin,
    QaadaChechiaMood.fly,
  ];

  late final AnimationController _idle;
  late final AnimationController _reaction;
  late final AnimationController _blink;
  late final AnimationController _flight;
  late final AnimationController _ambient;
  Timer? _blinkTimer;
  Timer? _speechTimer;
  Timer? _moodTimer;
  Timer? _autoTimer;

  QaadaChechiaMood _mood = QaadaChechiaMood.idle;
  String? _phrase;
  int _phraseIndex = 0;
  int _autoStep = 0;
  Offset _dragOffset = Offset.zero;
  bool _dragging = false;
  bool _reduceMotion = false;
  bool _motionConfigured = false;

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _reaction = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          if (_mood != QaadaChechiaMood.fly) {
            setState(() => _mood = QaadaChechiaMood.idle);
          }
        }
      });
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
    );
    _flight = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            mounted &&
            _mood == QaadaChechiaMood.fly) {
          setState(() => _mood = QaadaChechiaMood.idle);
        }
      });
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 14000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_motionConfigured && reduceMotion == _reduceMotion) return;
    _motionConfigured = true;
    _reduceMotion = reduceMotion;
    _blinkTimer?.cancel();
    _autoTimer?.cancel();
    if (reduceMotion) {
      _idle
        ..stop()
        ..value = 0.5;
      _reaction
        ..stop()
        ..value = 0;
      _blink
        ..stop()
        ..value = 0;
      _flight
        ..stop()
        ..value = 0;
      _ambient
        ..stop()
        ..value = 0;
      _mood = QaadaChechiaMood.idle;
    } else {
      if (!_idle.isAnimating) _idle.repeat(reverse: true);
      if (!_ambient.isAnimating) _ambient.repeat();
      _blinkTimer = Timer.periodic(const Duration(milliseconds: 3400), (_) {
        if (!mounted || _mood != QaadaChechiaMood.idle) return;
        _blink.forward(from: 0).then((_) {
          if (mounted) _blink.reverse();
        });
      });
      _autoTimer = Timer.periodic(const Duration(milliseconds: 5600), (_) {
        _autoPlay();
      });
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _speechTimer?.cancel();
    _moodTimer?.cancel();
    _autoTimer?.cancel();
    _idle.dispose();
    _reaction.dispose();
    _blink.dispose();
    _flight.dispose();
    _ambient.dispose();
    super.dispose();
  }

  /// Playful motion that starts by itself (no haptics, no speech) so the
  /// home logo feels alive: hop, fly around, twirl.
  void _autoPlay() {
    if (!mounted || _reduceMotion || _dragging) return;
    if (_mood != QaadaChechiaMood.idle) return;
    if (_reaction.isAnimating || _flight.isAnimating) return;
    final mood = _autoCycle[_autoStep % _autoCycle.length];
    _autoStep++;
    setState(() => _mood = mood);
    if (mood == QaadaChechiaMood.fly) {
      _flight.forward(from: 0);
    } else {
      _reaction.forward(from: 0);
    }
  }

  void _showPhrase(String phrase) {
    _speechTimer?.cancel();
    setState(() => _phrase = phrase);
    _speechTimer = Timer(const Duration(milliseconds: 1900), () {
      if (mounted) setState(() => _phrase = null);
    });
  }

  void _react(QaadaChechiaMood mood, String phrase) {
    playHaptic(
      mood == QaadaChechiaMood.spin
          ? HapticFeedback.mediumImpact
          : HapticFeedback.lightImpact,
    );
    if (_flight.isAnimating) {
      _flight.stop();
      _flight.value = 0;
    }
    if (_reaction.isAnimating) {
      _reaction.stop();
    }
    setState(() => _mood = mood);
    _showPhrase(phrase);
    if (_reduceMotion) {
      _reaction.value = 0;
      _moodTimer?.cancel();
      _moodTimer = Timer(const Duration(milliseconds: 650), () {
        if (mounted && _mood == mood) {
          setState(() => _mood = QaadaChechiaMood.idle);
        }
      });
    } else {
      _reaction.forward(from: 0);
    }
  }

  void _onTap() {
    final phrase = _tapPhrases[_phraseIndex % _tapPhrases.length];
    _phraseIndex++;
    _react(QaadaChechiaMood.cheer, phrase);
  }

  void _onDoubleTap() => _react(QaadaChechiaMood.spin, 'ووه! دورة كاملة!');

  void _onLongPress() => _react(QaadaChechiaMood.shh, 'ششش… ما تقولهاش!');

  void _onPanUpdate(DragUpdateDetails details) {
    if (!widget.enableDrag) return;
    if (_flight.isAnimating) {
      _flight.stop();
      _flight.value = 0;
    }
    setState(() {
      _dragging = true;
      if (_mood == QaadaChechiaMood.fly) _mood = QaadaChechiaMood.idle;
      _dragOffset = Offset(
        (_dragOffset.dx + details.delta.dx).clamp(-34.0, 34.0),
        (_dragOffset.dy + details.delta.dy).clamp(-22.0, 26.0),
      );
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (!widget.enableDrag) return;
    playHaptic(HapticFeedback.selectionClick);
    setState(() {
      _dragging = false;
      _dragOffset = Offset.zero;
    });
    _showPhrase('رجعت لبلاصتي!');
  }

  @override
  Widget build(BuildContext context) {
    final speechHeight = widget.showSpeech
        ? 46.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4)
        : 0.0;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      hint: 'اضغط عليها باش تتفاعل، اضغط مرتين للدوران، '
          'اضغط مطولاً للمفاجأة، ولا اسحبها',
      onTap: _onTap,
      child: ExcludeSemantics(
        child: SizedBox(
          width: widget.size,
          height: widget.size + speechHeight,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              if (widget.showSpeech)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: speechHeight,
                  child: _SpeechBubble(phrase: _phrase),
                ),
              Positioned(
                top: speechHeight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onTap,
                  onDoubleTap: _onDoubleTap,
                  onLongPress: _onLongPress,
                  onPanUpdate: widget.enableDrag ? _onPanUpdate : null,
                  onPanEnd: widget.enableDrag ? _onPanEnd : null,
                  child: AnimatedBuilder(
                    animation: Listenable.merge(
                      [_idle, _reaction, _blink, _flight, _ambient],
                    ),
                    builder: (context, child) {
                      final reduce = _reduceMotion;
                      final idleWave = reduce
                          ? 0.0
                          : math.sin(_idle.value * math.pi);
                      final ambient = reduce ? 0.0 : _ambient.value;
                      final p = reduce ? 0.0 : _reaction.value;
                      final pulse = math.sin(p * math.pi);
                      final fly = reduce ? 0.0 : _flight.value;
                      final flyEnvelope = (fly > 0 && fly < 1)
                          ? math.sin(fly * math.pi)
                          : 0.0;

                      // Soft breathing drift: slow bob, tiny side float.
                      var dx =
                          _dragOffset.dx * 0.38 +
                          math.sin(ambient * math.pi * 2) * 3.0;
                      var dy =
                          -idleWave * 5 +
                          _dragOffset.dy * 0.30 +
                          (reduce
                              ? 0.0
                              : math.sin(ambient * math.pi * 4) * 1.6);
                      var rotation =
                          idleWave * 0.014 +
                          math.sin(ambient * math.pi * 2) * 0.018 +
                          _dragOffset.dx / 240;
                      var scaleX = 1 + idleWave * 0.008;
                      var scaleY = 1 + idleWave * 0.012;
                      var excitement = 0.0;
                      var tasselSway = reduce
                          ? 0.0
                          : math.sin(_idle.value * math.pi * 2) * 0.055 +
                                math.sin(ambient * math.pi * 6) * 0.02;

                      switch (_mood) {
                        case QaadaChechiaMood.idle:
                          break;
                        case QaadaChechiaMood.cheer:
                          dy -= pulse * 22;
                          dx += math.sin(p * math.pi * 2) * 5;
                          scaleX += pulse * 0.06;
                          scaleY -= pulse * 0.045;
                          excitement = reduce ? 0.9 : pulse;
                          tasselSway += pulse * 0.18;
                        case QaadaChechiaMood.spin:
                          rotation +=
                              Curves.easeInOutCubic.transform(p) * math.pi * 2;
                          dy -= pulse * 10;
                          scaleX += pulse * 0.035;
                          scaleY += pulse * 0.035;
                          excitement = reduce ? 0.9 : pulse;
                          tasselSway += pulse * 0.28;
                        case QaadaChechiaMood.shh:
                          rotation += math.sin(p * math.pi * 4) * 0.025;
                          scaleX -= pulse * 0.025;
                          scaleY -= pulse * 0.025;
                          excitement = reduce ? 0.45 : pulse * 0.55;
                          tasselSway -= pulse * 0.10;
                        case QaadaChechiaMood.fly:
                          // Rises in an S-curve, twirls once mid-air, then
                          // lands back in place with a soft glow burst.
                          rotation +=
                              Curves.easeInOutCubic.transform(fly) *
                              math.pi *
                              2;
                          dx += math.sin(fly * math.pi * 2) * 46 * flyEnvelope;
                          dy -= flyEnvelope * 82;
                          rotation +=
                              math.sin(fly * math.pi * 4) *
                              0.12 *
                              flyEnvelope;
                          scaleX += flyEnvelope * 0.12;
                          scaleY += flyEnvelope * 0.12;
                          excitement = reduce ? 0.9 : flyEnvelope;
                          tasselSway += flyEnvelope * 0.34;
                      }
                      if (_dragging) {
                        excitement = math.max(excitement, 0.35);
                        tasselSway += _dragOffset.dx / 180;
                      }

                      // Blink becomes a tiny squash of the raster mascot.
                      final blinkSquash = _reduceMotion
                          ? 0.0
                          : math.sin(_blink.value * math.pi) * 0.02;
                      scaleY -= blinkSquash;
                      rotation += tasselSway * 0.12 + excitement * 0.01;
                      final matrix = Matrix4.identity()
                        ..translateByDouble(dx, dy, 0, 1)
                        ..rotateZ(rotation)
                        ..scaleByDouble(scaleX, scaleY, 1, 1);

                      // The approved raster mascot itself moves and talks:
                      // same gestures/phrases, exact mockup artwork.
                      return SizedBox(
                        width: widget.size,
                        height: widget.size,
                        child: Transform(
                          transform: matrix,
                          alignment: Alignment.center,
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: -widget.size * 0.5,
                                top: -widget.size * 0.5,
                                width: widget.size * 2,
                                height: widget.size * 2,
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _LogoAuraPainter(
                                      size: widget.size,
                                      ambient: ambient,
                                      idle: idleWave,
                                      fly: fly,
                                      reduceMotion: reduce,
                                    ),
                                  ),
                                ),
                              ),
                              QaadaMascotImage(width: widget.size),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// هالة ذهبية + نجوم ياسمين تدور حوالين الشعار، وتشعل شرارات وقت الطيران.
class _LogoAuraPainter extends CustomPainter {
  const _LogoAuraPainter({
    required this.size,
    required this.ambient,
    required this.idle,
    required this.fly,
    required this.reduceMotion,
  });

  final double size;
  final double ambient;
  final double idle;
  final double fly;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final center = Offset(canvasSize.width / 2, canvasSize.height / 2);
    final half = size / 2;
    final flyEnvelope = (fly > 0 && fly < 1) ? math.sin(fly * math.pi) : 0.0;

    final glowRadius = half * (1.7 + idle * 0.05 + flyEnvelope * 0.25);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.accentGold.withValues(
            alpha: 0.30 + idle * 0.06 + flyEnvelope * 0.22,
          ),
          AppColors.accentGold.withValues(alpha: 0.10 + flyEnvelope * 0.10),
          AppColors.accentGold.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    if (reduceMotion) return;

    // حلقة ذهبية متقطّعة تدور بشويّة حوالين الشعار.
    final ringRect = Rect.fromCircle(
      center: center,
      radius: half * (1.5 + idle * 0.03 + flyEnvelope * 0.12),
    );
    const dashCount = 10;
    final dashPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.5 + flyEnvelope * 1.5;
    final sweep = math.pi * 2 / dashCount;
    for (var i = 0; i < dashCount; i++) {
      final start = ambient * math.pi * 2 + i * sweep;
      final isEven = i.isEven;
      dashPaint.color = AppColors.accentGold.withValues(
        alpha: ((isEven ? 0.34 : 0.16) + flyEnvelope * 0.34).clamp(0.0, 1.0),
      );
      canvas.drawArc(
        ringRect,
        start,
        sweep * (isEven ? 0.48 : 0.28),
        false,
        dashPaint,
      );
    }

    // نجوم ياسمين تلمع وتدور حوالين الشعار.
    const starCount = 7;
    for (var i = 0; i < starCount; i++) {
      final direction = i.isEven ? 1.0 : -1.0;
      final angle =
          ambient * math.pi * 2 * direction +
          i * (math.pi * 2 / starCount);
      final orbit =
          half * (1.56 + 0.10 * math.sin(ambient * math.pi * 4 + i * 1.3));
      final pos = Offset(
        center.dx + math.cos(angle) * orbit,
        center.dy + math.sin(angle) * orbit * 0.94,
      );
      final twinkle = 0.5 + 0.5 * math.sin(ambient * math.pi * 6 + i * 1.7);
      final starSize = half * (0.06 + 0.055 * twinkle) * (1 + flyEnvelope * 0.7);
      _star(
        canvas,
        pos,
        starSize,
        i % 3 == 0 ? AppColors.jasmine : AppColors.accentGold,
        (0.30 + 0.55 * twinkle) * (0.7 + flyEnvelope * 0.3),
      );
    }

    // شرارات ذهبية تتناثر وقت الطيران.
    if (flyEnvelope > 0.01) {
      for (var i = 0; i < 12; i++) {
        final life = ((i * 0.31) + fly * 1.6) % 1.0;
        final angle = i * 2.3999 + fly * 5;
        final dist = half * (0.65 + life * 1.15) * (0.6 + flyEnvelope * 0.5);
        final pos = Offset(
          center.dx + math.cos(angle) * dist,
          center.dy +
              math.sin(angle) * dist * 0.85 +
              half * 0.28 * life,
        );
        final twinkle = math.sin(life * math.pi);
        _star(
          canvas,
          pos,
          half * (0.10 + 0.08 * twinkle),
          i.isEven ? AppColors.accentGold : AppColors.jasmine,
          twinkle * flyEnvelope * 0.9,
        );
      }
    }
  }

  void _star(
    Canvas canvas,
    Offset centre,
    double outer,
    Color color,
    double alpha,
  ) {
    if (outer <= 0.3 || alpha <= 0.01) return;
    final inner = outer * 0.34;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 4;
      final point = Offset(
        centre.dx + math.cos(angle) * radius,
        centre.dy + math.sin(angle) * radius,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()..color = color.withValues(alpha: alpha.clamp(0.0, 1.0)),
    );
  }

  @override
  bool shouldRepaint(_LogoAuraPainter oldDelegate) =>
      oldDelegate.size != size ||
      oldDelegate.ambient != ambient ||
      oldDelegate.idle != idle ||
      oldDelegate.fly != fly ||
      oldDelegate.reduceMotion != reduceMotion;
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.phrase});

  final String? phrase;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.88, end: 1).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: child,
        ),
      ),
      child: phrase == null
          ? const SizedBox.shrink(key: ValueKey('no-phrase'))
          : Center(
              key: ValueKey(phrase),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  Container(
                    constraints: const BoxConstraints(maxWidth: 230),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.accentGold,
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryDeep.withValues(alpha: 0.22),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      phrase!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppType.label.copyWith(
                        color: AppColors.primaryDeep,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -5,
                    child: Transform.rotate(
                      angle: math.pi / 4,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceRaised,
                          border: Border(
                            right: BorderSide(
                              color: AppColors.accentGold,
                              width: 1.4,
                            ),
                            bottom: BorderSide(
                              color: AppColors.accentGold,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
