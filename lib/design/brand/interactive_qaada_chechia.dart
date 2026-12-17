import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/feedback.dart';
import '../app_colors.dart';
import '../app_type.dart';
import 'qaada_logo.dart';

/// Reaction states exposed for tests and design tooling.
enum QaadaChechiaMood { idle, cheer, spin, shh }

/// The living Qaada chechia.
///
/// Idle motion is deliberately quiet: a slow breath/bob, an occasional
/// blink and a small tassel sway. Taps, double-taps, long-presses and drags
/// produce short, playful reactions with rotating Tunisian phrases. Reduced
/// motion keeps the face/phrase changes but removes travelling motion.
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

  late final AnimationController _idle;
  late final AnimationController _reaction;
  late final AnimationController _blink;
  Timer? _blinkTimer;
  Timer? _speechTimer;
  Timer? _moodTimer;

  QaadaChechiaMood _mood = QaadaChechiaMood.idle;
  String? _phrase;
  int _phraseIndex = 0;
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
          setState(() => _mood = QaadaChechiaMood.idle);
        }
      });
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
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
    } else {
      if (!_idle.isAnimating) _idle.repeat(reverse: true);
      _blinkTimer = Timer.periodic(const Duration(milliseconds: 3400), (_) {
        if (!mounted || _mood != QaadaChechiaMood.idle) return;
        _blink.forward(from: 0).then((_) {
          if (mounted) _blink.reverse();
        });
      });
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _speechTimer?.cancel();
    _moodTimer?.cancel();
    _idle.dispose();
    _reaction.dispose();
    _blink.dispose();
    super.dispose();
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
    setState(() {
      _dragging = true;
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
    final speechHeight = widget.showSpeech ? 46.0 : 0.0;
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
                    animation: Listenable.merge([_idle, _reaction, _blink]),
                    builder: (context, child) {
                      final idleWave =
                          _reduceMotion ? 0.0 : math.sin(_idle.value * math.pi);
                      final p = _reduceMotion ? 0.0 : _reaction.value;
                      final pulse = math.sin(p * math.pi);
                      var dx = _dragOffset.dx * 0.38;
                      var dy = -idleWave * 4 + _dragOffset.dy * 0.30;
                      var rotation = idleWave * 0.012 + _dragOffset.dx / 240;
                      var scaleX = 1 + idleWave * 0.008;
                      var scaleY = 1 + idleWave * 0.012;
                      var excitement = 0.0;
                      var tasselSway = _reduceMotion
                          ? 0.0
                          : math.sin(_idle.value * math.pi * 2) * 0.055;

                      switch (_mood) {
                        case QaadaChechiaMood.idle:
                          break;
                        case QaadaChechiaMood.cheer:
                          dy -= pulse * 20;
                          scaleX += pulse * 0.055;
                          scaleY -= pulse * 0.045;
                          excitement = _reduceMotion ? 0.9 : pulse;
                          tasselSway += pulse * 0.16;
                        case QaadaChechiaMood.spin:
                          rotation +=
                              Curves.easeInOutCubic.transform(p) * math.pi * 2;
                          dy -= pulse * 10;
                          scaleX += pulse * 0.035;
                          scaleY += pulse * 0.035;
                          excitement = _reduceMotion ? 0.9 : pulse;
                          tasselSway += pulse * 0.28;
                        case QaadaChechiaMood.shh:
                          rotation += math.sin(p * math.pi * 4) * 0.025;
                          scaleX -= pulse * 0.025;
                          scaleY -= pulse * 0.025;
                          excitement = _reduceMotion ? 0.45 : pulse * 0.55;
                          tasselSway -= pulse * 0.10;
                      }
                      if (_dragging) {
                        excitement = math.max(excitement, 0.35);
                        tasselSway += _dragOffset.dx / 180;
                      }

                      final blink = _reduceMotion
                          ? 0.0
                          : math.sin(_blink.value * math.pi);
                      final eyeOffset = Offset(
                        _dragOffset.dx / 5,
                        _dragOffset.dy / 7 - pulse * 2,
                      );
                      final matrix = Matrix4.identity()
                        ..translateByDouble(dx, dy, 0, 1)
                        ..rotateZ(rotation)
                        ..scaleByDouble(scaleX, scaleY, 1, 1);

                      return Transform(
                        transform: matrix,
                        alignment: Alignment.bottomCenter,
                        child: QaadaLogoMark(
                          size: widget.size,
                          blinkAmount: blink,
                          eyeOffset: eyeOffset,
                          tasselSway: tasselSway,
                          excitement: excitement,
                          shh: _mood == QaadaChechiaMood.shh,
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

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.phrase});

  final String? phrase;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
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
