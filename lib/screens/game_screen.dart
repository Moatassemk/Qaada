import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../game_controller.dart';
import '../audio/game_audio.dart';
import '../models.dart';
import '../settings_controller.dart';
import '../theme.dart';
import '../utils.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/flip_card.dart';
import '../widgets/pulsing_timer.dart';
import '../widgets/score_pop.dart';
import '../widgets/scoreboard.dart';
import '../games/game_ui.dart';
import '../widgets/animated_background.dart';
import '../widgets/arch_frame.dart';
import '../widgets/card_face.dart';
import '../widgets/fun_motion.dart';
import '../reporting/card_report.dart';
import '../widgets/report_card_button.dart';

const EdgeInsetsGeometry _pagePadding = AppSpace.page;

Color _teamColor(int index) => AppTeams.color(index);

// Light tints that stay readable on the night field.
const Color _checkLight = Color(0xFF7FD1A0);
const Color _skipLight = Color(0xFFFF9E88);

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.settings});

  final GameSettings settings;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameController _controller;
  GameAudio? _audio;
  bool _showConfetti = false;
  GamePhase? _lastPhase;
  int _lastSeconds = -1;

  @override
  void initState() {
    super.initState();
    _controller = _newController();
    _observeController(_controller);
    WakelockPlus.enable().catchError((Object _) {});
  }

  void _observeController(GameController controller) {
    _lastPhase = controller.phase;
    _lastSeconds = controller.secondsLeft;
    controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    final controller = _controller;
    if (controller.phase == GamePhase.playing &&
        controller.secondsLeft != _lastSeconds &&
        controller.secondsLeft > 0 &&
        controller.secondsLeft <= 5) {
      _playAudio(GameCue.tick);
    }
    if (controller.phase == GamePhase.turnEnd &&
        _lastPhase != GamePhase.turnEnd) {
      _playAudio(GameCue.turnEnd);
    }
    if (controller.phase == GamePhase.gameOver &&
        _lastPhase != GamePhase.gameOver) {
      _playAudio(GameCue.win);
    }
    _lastPhase = controller.phase;
    _lastSeconds = controller.secondsLeft;
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    final audio = _audio;
    if (audio != null) unawaited(audio.dispose());
    WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

  void _restart() {
    final old = _controller;
    old.removeListener(_onControllerChanged);
    setState(() {
      _controller = _newController();
      _showConfetti = false;
    });
    _observeController(_controller);
    old.dispose();
  }

  GameController _newController() {
    final settings = SettingsController.instance;
    return GameController(
      widget.settings,
      soundEnabled: false,
      hapticsEnabled: settings.hapticsOn,
    );
  }

  void _playAudio(GameCue cue) {
    if (!SettingsController.instance.soundOn) return;
    (_audio ??= GameAudio()).play(cue);
  }

  Future<void> _confirmExit() async {
    final leave = await showQaadaDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نخرجو من اللعبة؟'),
        content: const Text('النقاط الحالية باش تضيع.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('لا، نكمّلو'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('إيه، نخرج'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildPhase(GameController c) {
    return switch (c.phase) {
      GamePhase.ready => _ReadyView(
          controller: c,
          onTick: () => _playAudio(GameCue.tick),
        ),
      GamePhase.countdown => _CountdownView(controller: c),
      GamePhase.playing => _PlayingView(
          controller: c,
          onExit: _confirmExit,
          onCorrect: () => _playAudio(GameCue.success),
          onSkipped: () => _playAudio(GameCue.skip),
        ),
      GamePhase.steal => _StealView(controller: c),
      GamePhase.turnEnd => _TurnEndView(controller: c),
      GamePhase.gameOver => _GameOverView(
          controller: c,
          onRestart: _restart,
          onHome: () => Navigator.of(context).popUntil((r) => r.isFirst),
          hapticsEnabled: c.hapticsEnabled,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmExit();
      },
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final c = _controller;
          // Trigger confetti when game ends
          if (c.phase == GamePhase.gameOver && !_showConfetti) {
            _showConfetti = true;
          }
          final night =
              c.phase == GamePhase.playing || c.phase == GamePhase.steal;
          return Stack(
            children: [
              Scaffold(
                backgroundColor:
                    night ? AppColors.primaryDeep : AppColors.surface,
                body: AnimatedBackground(
                  gradient: night ? AppGradients.primary : AppGradients.surface,
                  child: SafeArea(
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? AppMotion.instant
                          : AppMotion.pageTransition,
                      transitionBuilder: (child, animation) => AnimatedBuilder(
                        animation: animation,
                        child: child,
                        builder: (context, child) => Opacity(
                          opacity: animation.value,
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              AppMotion.pageSlideDistance *
                                  (1 - animation.value),
                            ),
                            child: Transform.scale(
                              scale: 0.985 + 0.015 * animation.value,
                              child: Transform.rotate(
                                angle: (1 - animation.value) * 0.008,
                                child: child,
                              ),
                            ),
                          ),
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey<GamePhase>(c.phase),
                        child: _buildPhase(c),
                      ),
                    ),
                  ),
                ),
              ),
              if (_showConfetti)
                ConfettiBurst(
                  trigger: true,
                  onComplete: () => setState(() => _showConfetti = false),
                  particleCount: 40,
                  duration: AppMotion.confetti,
                ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الاستعداد: مين دورو ونوع التحدّي
// ---------------------------------------------------------------------------

class _ReadyView extends StatefulWidget {
  const _ReadyView({required this.controller, required this.onTick});

  final GameController controller;
  final VoidCallback onTick;

  @override
  State<_ReadyView> createState() => _ReadyViewState();
}

class _ReadyViewState extends State<_ReadyView> {
  int? _countdown;
  Timer? _countdownTimer;

  void _startCountdown() {
    if (_countdown != null) return;
    setState(() => _countdown = 3);
    _playTick();
    _countdownTimer = Timer.periodic(AppMotion.countdownStep, (timer) {
      final current = _countdown;
      if (current == null) {
        timer.cancel();
        return;
      }
      if (current == 1) {
        timer.cancel();
        setState(() => _countdown = null);
        widget.controller.startTurn();
        return;
      }
      setState(() => _countdown = current - 1);
      _playTick();
    });
  }

  void _playTick() {
    widget.onTick();
    playHaptic(HapticFeedback.selectionClick);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Stack(
      children: [
        Padding(
          padding: _pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScoreBoard(
                teamNames: c.settings.teamNames,
                scores: c.scores,
                currentTeam: c.currentTeam,
                targetScore: c.settings.targetScore,
              ),
              const SizedBox(height: AppSpace.md),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const QaadaChechiaCompanion(
                              size: 82,
                              mood: QaadaChechiaCompanionMood.cheer,
                              phrases: ['يلا نبداو!', 'شكون حاضر؟', 'ركّزوا!'],
                              showPhrase: true,
                            ),
                            const SizedBox(height: AppSpace.sm),
                            QaadaTurnBanner(
                              text:
                                  'الدور ${c.turnsPlayed + 1} — ${c.currentTeamName}',
                              icon: Icons.groups_rounded,
                              color: _teamColor(c.currentTeam),
                            ),
                            const SizedBox(height: AppSpace.sm),
                            Text(
                              'الدور ${c.turnsPlayed + 1}',
                              textAlign: TextAlign.center,
                              style: AppType.title.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: AppSpace.xs),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TeamMark(teamIndex: c.currentTeam, size: 24),
                                const SizedBox(width: AppSpace.sm),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      c.currentTeamName,
                                      textAlign: TextAlign.center,
                                      style: AppType.teamName.copyWith(
                                        color: _teamColor(c.currentTeam),
                                        fontSize: 36,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpace.lg),
                            _ModeCard(
                              kind: c.turnKind,
                              pack: c.settings.packs.length == 1
                                  ? c.settings.packs.single
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              BigButton(
                label: _countdown == null ? 'يلا نبداو!' : 'استعدّو',
                variant: BigButtonVariant.primary,
                icon: directionalForwardIcon(Directionality.of(context)),
                iconTextDirection: TextDirection.ltr,
                iconPosition: IconPosition.end,
                onPressed: _countdown == null ? _startCountdown : null,
              ),
            ],
          ),
        ),
        if (_countdown case final countdown?)
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: AppColors.surface.withValues(alpha: 0.94),
                child: Center(
                  child: QaadaCountdownPhase(value: countdown),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.kind, this.pack});

  final CardKind kind;
  final CardPack? pack;

  @override
  Widget build(BuildContext context) {
    final isTaboo = kind == CardKind.taboo;
    final accent = isTaboo ? AppColors.primary : AppColors.accentGold;
    final title = isTaboo ? 'ما تقولهاش!' : 'مثّل!';
    final body = pack?.instruction ??
        (isTaboo
            ? 'اشرح الكلمة من غير الكلمات الممنوعة.'
            : 'مثّل الموقف من غير ما تحكي.');
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return QaadaEntrance(
      beginRotation: isTaboo ? -0.012 : 0.012,
      child: SizedBox(
        height: (224 + (scale - 1) * 56).clamp(224.0, 300.0),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.35,
          child: ArchFrame(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 18, 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                QaadaPulse(
                  maxScale: 1.08,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isTaboo
                          ? Icons.record_voice_over_rounded
                          : Icons.theater_comedy_rounded,
                      color: accent,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppType.sectionTitle.copyWith(
                    fontSize: 26,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.bodySmall.copyWith(
                    color: AppColors.onSurfaceMuted,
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

// ---------------------------------------------------------------------------
// العد التنازلي 3-2-1
// ---------------------------------------------------------------------------

class _CountdownView extends StatelessWidget {
  const _CountdownView({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScoreBoard(
            teamNames: c.settings.teamNames,
            scores: c.scores,
            currentTeam: c.currentTeam,
          ),
          const Spacer(),
          Center(
            child: Text(
              'استعدّو',
              style: AppType.title.copyWith(color: AppColors.onSurface),
            ),
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                c.currentTeamName,
                textAlign: TextAlign.center,
                style: AppType.teamName.copyWith(
                  color: _teamColor(c.currentTeam),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          QaadaCountdownPhase(value: c.countdown),
          const SizedBox(height: AppSpace.sm),
          Text(
            'الدور يبدا توّة…',
            textAlign: TextAlign.center,
            style: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الدور: المؤقّت والكارت وأزرار صحيح/فوّت/قالها
// ---------------------------------------------------------------------------

class _FlipCardWrapper extends StatelessWidget {
  final GameCard card;
  final CardPack? pack;
  final VoidCallback onFlip;
  const _FlipCardWrapper({
    super.key,
    required this.card,
    required this.pack,
    required this.onFlip,
  });

  @override
  Widget build(BuildContext context) {
    final isTaboo = card.kind == CardKind.taboo;
    return FlipCard(
      duration: AppMotion.cardSwap,
      curve: AppMotion.cardSwapCurve,
      front: CardFace(card: card, pack: pack),
      back: CardFace(card: card, pack: pack, showAnswer: !isTaboo),
    );
  }
}

class _PlayingView extends StatefulWidget {
  const _PlayingView({
    required this.controller,
    required this.onExit,
    required this.onCorrect,
    required this.onSkipped,
  });

  final GameController controller;
  final VoidCallback onExit;
  final VoidCallback onCorrect;
  final VoidCallback onSkipped;

  @override
  State<_PlayingView> createState() => _PlayingViewState();
}

class _PlayingViewState extends State<_PlayingView> {
  double _cardExitOffset = -24;
  bool _cardSwitcherPrimed = false;
  int _scorePopSerial = 0;
  String _scorePopLabel = '+1';
  Color _scorePopColor = AppColors.success;
  Timer? _undoTimer;
  bool _undoVisible = false;
  String _undoLabel = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _cardSwitcherPrimed = true);
    });
  }

  void _markCorrect() {
    setState(() {
      _cardExitOffset = -AppMotion.cardSwapSlideDistance;
      _scorePopSerial++;
      _scorePopLabel = '+1';
      _scorePopColor = _checkLight;
    });
    widget.onCorrect();
    widget.controller.markCorrect();
    _showUndo('صحيح');
  }

  void _markSkipped() {
    setState(() {
      _cardExitOffset = AppMotion.cardSwapSlideDistance;
      _scorePopSerial++;
      _scorePopLabel = '−1';
      _scorePopColor = _skipLight;
    });
    widget.onSkipped();
    widget.controller.markSkipped();
    _showUndo('فوّت');
  }

  void _markFoul() {
    setState(() {
      _cardExitOffset = 24;
      _scorePopSerial++;
      _scorePopLabel = 'قالها! −1';
      _scorePopColor = _skipLight;
    });
    widget.controller.markFoul();
    _showUndo('قالها');
  }

  /// «تراجع» يبقى ظاهر 4 ثواني برك بعد كل ضغطة.
  void _showUndo(String label) {
    _undoTimer?.cancel();
    setState(() {
      _undoVisible = true;
      _undoLabel = label;
    });
    _undoTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _undoVisible = false);
    });
  }

  void _undo() {
    _undoTimer?.cancel();
    if (!widget.controller.canUndo) {
      setState(() => _undoVisible = false);
      return;
    }
    widget.controller.undoLast();
    setState(() {
      _undoVisible = false;
      _cardExitOffset = 0;
    });
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final card = c.currentCard;
    final total = c.settings.turnSeconds;
    CardPack? cardPack;
    if (card != null) {
      for (final pack in c.settings.packs) {
        if (pack.taboo.contains(card) || pack.charades.contains(card)) {
          cardPack = pack;
          break;
        }
      }
    }
    final cardKey = ValueKey<int>(c.cardSerial);

    return Stack(
      children: [
        Padding(
          padding: _pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: _TeamPill(
                          name: c.currentTeamName,
                          teamIndex: c.currentTeam,
                        ),
                      ),
                    ),
                    QaadaChechiaCompanion(
                      size: 40,
                      mood: c.secondsLeft <= 10
                          ? QaadaChechiaCompanionMood.worried
                          : QaadaChechiaCompanionMood.thinking,
                      phrases: const ['بسرعة!', 'ما تقولهاش!', 'ركّز!'],
                    ),
                    const SizedBox(width: AppSpace.xs),
                    _CountChip(
                      icon: Icons.check_rounded,
                      value: c.turnCorrect,
                      color: _checkLight,
                      semanticLabel: 'صحيح ${c.turnCorrect}',
                    ),
                    const SizedBox(width: AppSpace.xs),
                    _CountChip(
                      icon: Icons.close_rounded,
                      value: c.turnSkipped,
                      color: _skipLight,
                      semanticLabel: 'فوّت ${c.turnSkipped}',
                    ),
                    const SizedBox(width: AppSpace.sm),
                    _RoundOutlineButton(
                      icon: Icons.close_rounded,
                      tooltip: 'خروج',
                      onTap: widget.onExit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1,
                    child: Semantics(
                      label: 'باقي ${c.secondsLeft} ثانية',
                      liveRegion: c.secondsLeft == 10 || c.secondsLeft == 5,
                      child: ExcludeSemantics(
                        child: PulsingTimer(
                          active: c.secondsLeft <= 10,
                          child: Text(
                            '${c.secondsLeft}',
                            style: AppType.countdown.copyWith(
                              fontSize: 44,
                              height: 1,
                              color: c.secondsLeft <= 10
                                  ? _skipLight
                                  : AppColors.cardFace,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: QaadaAnimatedProgress(
                      value: total == 0 ? 0 : c.secondsLeft / total,
                      minHeight: 8,
                      urgent: c.secondsLeft <= 10,
                      color: c.secondsLeft <= 10
                          ? _skipLight
                          : AppColors.accentGold,
                      backgroundColor:
                          AppColors.cardFace.withValues(alpha: 0.18),
                    ),
                  ),
                  if (card != null)
                    ReportCardButton(
                      target: _reportTarget(c, card, cardPack),
                      color: AppColors.cardFace,
                      onSheetOpen: c.pauseTimer,
                      onSheetClose: c.resumeTimer,
                    ),
                  QaadaPressable(
                    haptic: true,
                    child: TextButton.icon(
                      onPressed: _markFoul,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFFC2B5),
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpace.xs,
                        ),
                        minimumSize: const Size(0, 44),
                        textStyle: AppType.label.copyWith(
                          color: const Color(0xFFFFC2B5),
                          fontSize: 12,
                        ),
                      ),
                      icon: const Icon(Icons.gavel_rounded, size: 14),
                      label: const Text('قالها!'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: card == null || !_cardSwitcherPrimed
                          ? const SizedBox.shrink(key: ValueKey('empty'))
                          : AnimatedSwitcher(
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? AppMotion.instant
                                  : AppMotion.cardSwap,
                              switchInCurve: AppMotion.cardSwapCurve,
                              switchOutCurve: AppMotion.cardSwapCurve,
                              layoutBuilder: (currentChild, previousChildren) =>
                                  Stack(
                                alignment: Alignment.center,
                                children: [
                                  ...previousChildren,
                                  if (currentChild != null) currentChild,
                                ],
                              ),
                              transitionBuilder: (child, animation) {
                                return AnimatedBuilder(
                                  animation: animation,
                                  child: child,
                                  builder: (context, child) {
                                    final progress = animation.value;
                                    final isExiting = animation.status ==
                                        AnimationStatus.reverse;
                                    final offset = isExiting
                                        ? _cardExitOffset * (1 - progress)
                                        : AppMotion.cardSwapSlideDistance *
                                            (1 - progress);
                                    return Opacity(
                                      opacity: progress,
                                      child: Transform.translate(
                                        offset: Offset(0, offset),
                                        child: Transform.rotate(
                                          angle: (1 - progress) *
                                              (isExiting ? -0.018 : 0.018),
                                          child: Transform.scale(
                                            scale: 0.97 + 0.03 * progress,
                                            child: child,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                              child: _FlipCardWrapper(
                                key: cardKey,
                                card: card,
                                pack: cardPack,
                                onFlip: () {},
                              ),
                            ),
                    ),
                    SizedBox(
                      height: 44,
                      child: _UndoBar(
                        visible: _undoVisible,
                        label: _undoLabel,
                        onUndo: _undo,
                      ),
                    ),
                  ],
                ),
              ),
              if (c.streak >= 2 || c.isForehead) ...[
                const SizedBox(height: AppSpace.sm),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpace.sm,
                  children: [
                    if (c.streak >= 2)
                      QaadaStreakBadge(
                        streak: c.streak,
                        label: 'نار! سلسلة صحيحة',
                      ),
                    if (c.isForehead)
                      Chip(
                        label: Text('فوّت باقي: ${c.passesLeft}'),
                        avatar: const Icon(Icons.skip_next_rounded, size: 18),
                      ),
                    if (c.isForehead)
                      ChoiceChip(
                        label: const Text('تخمين أخير ×2'),
                        selected: c.doubleGuessArmed,
                        onSelected: (_) => c.armDoubleGuess(),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: QaadaPressable(
                      haptic: true,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _skipLight,
                          backgroundColor:
                              AppColors.danger.withValues(alpha: 0.20),
                          side: const BorderSide(
                            color: _skipLight,
                            width: 1.5,
                          ),
                          minimumSize: const Size(0, 64),
                          textStyle: AppType.button.copyWith(color: _skipLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        onPressed: _markSkipped,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              directionalSkipIcon(Directionality.of(context)),
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: const Text('فوّت \u200E−1'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    flex: 3,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        BigButton(
                          label: 'صحيح',
                          variant: BigButtonVariant.success,
                          icon: Icons.check_rounded,
                          iconPosition: IconPosition.start,
                          onPressed: _markCorrect,
                        ),
                        if (_scorePopSerial > 0 && _scorePopLabel == '+1')
                          Positioned(
                            top: -54,
                            child: IgnorePointer(
                              child: QaadaSparkleBurst(
                                trigger: _scorePopSerial,
                                color: _checkLight,
                              ),
                            ),
                          ),
                        if (_scorePopSerial > 0)
                          PositionedDirectional(
                            start: 0,
                            end: 0,
                            top: -AppSpace.xl,
                            child: IgnorePointer(
                              child: ScorePop(
                                key: ValueKey<int>(_scorePopSerial),
                                label: _scorePopLabel,
                                color: _scorePopColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StealView extends StatelessWidget {
  const _StealView({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final team = c.stealTeam ?? 0;
    return Padding(
      padding: _pagePadding,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const QaadaChechiaCompanion(
                size: 72,
                mood: QaadaChechiaCompanionMood.worried,
                phrases: ['فرصة السرقة!', 'خمّنو بسرعة!'],
                showPhrase: true,
              ),
              const Text(
                'فرصة السرقة!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: AppColors.cardFace,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                c.stealFromFoul
                    ? 'قالها! ${c.settings.teamNames[team]} ينجم يسرق نقطة بالتخمين الصحيح.'
                    : 'وفى الوقت! ${c.settings.teamNames[team]} ينجم يسرق نقطة بالتخمين الصحيح.',
                textAlign: TextAlign.center,
                style: AppType.body.copyWith(color: AppColors.cardFace),
              ),
              const SizedBox(height: AppSpace.lg),
              QaadaPulse(
                active: c.stealSecondsLeft <= 3,
                maxScale: 1.12,
                child: Text(
                  '${c.stealSecondsLeft}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    color: AppColors.accentGold,
                  ),
                ),
              ),
              QaadaAnimatedProgress(
                value: c.stealSecondsLeft / 10,
                urgent: c.stealSecondsLeft <= 3,
                color: AppColors.accentGold,
              ),
              const SizedBox(height: AppSpace.lg),
              BigButton(
                label: 'سرقوها! +1',
                variant: BigButtonVariant.gold,
                icon: Icons.emoji_events_rounded,
                onPressed: () => c.resolveSteal(true),
              ),
              const SizedBox(height: AppSpace.md),
              BigButton(
                label: 'ما سرقوهاش',
                variant: BigButtonVariant.ghost,
                onPressed: () => c.resolveSteal(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط صغير فوق الكارت: يبيّن آخر ضغطة ويسمح بالتراجع لثواني.
class _UndoBar extends StatelessWidget {
  const _UndoBar({
    required this.visible,
    required this.label,
    required this.onUndo,
  });

  final bool visible;
  final String label;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? AppMotion.instant
        : AppMotion.short;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.4),
        duration: duration,
        curve: AppMotion.expressive,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: duration,
          child: Container(
            padding: const EdgeInsetsDirectional.only(start: 14, end: 2),
            constraints: const BoxConstraints(minHeight: 44),
            decoration: BoxDecoration(
              color: AppColors.primaryDeep.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: AppColors.cardFace.withValues(alpha: 0.24),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.undo_rounded,
                  size: 16,
                  color: AppColors.cardFace,
                ),
                const SizedBox(width: AppSpace.xs),
                Flexible(
                  child: Text(
                    'آخر ضغطة: $label',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.label.copyWith(color: AppColors.cardFace),
                  ),
                ),
                TextButton(
                  onPressed: onUndo,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accentGold,
                    minimumSize: const Size(0, 44),
                    textStyle: AppType.button.copyWith(
                      color: AppColors.accentGold,
                    ),
                  ),
                  child: const Text('تراجع'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.icon,
    required this.value,
    required this.color,
    required this.semanticLabel,
  });

  final IconData icon;
  final int value;
  final Color color;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          height: 34,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.cardFace.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: AppColors.cardFace.withValues(alpha: 0.14),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 14),
              const SizedBox(width: 3),
              QaadaPhaseSwitcher(
                duration: AppMotion.fast,
                slide: const Offset(0, 5),
                child: Text(
                  '$value',
                  key: ValueKey<int>(value),
                  style: AppType.tally.copyWith(
                    color: AppColors.cardFace,
                    fontSize: 15,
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

class _TeamPill extends StatelessWidget {
  const _TeamPill({required this.name, required this.teamIndex});

  final String name;
  final int teamIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: AppColors.cardFace.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeamMark(
            teamIndex: teamIndex,
            size: 10,
            color: AppColors.cardFace,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: QaadaPhaseSwitcher(
              duration: AppMotion.fast,
              slide: const Offset(0, 5),
              child: Text(
                name,
                key: ValueKey<String>(name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.label.copyWith(
                  color: AppColors.cardFace,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundOutlineButton extends StatelessWidget {
  const _RoundOutlineButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return QaadaPressable(
      haptic: true,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(
              color: AppColors.cardFace.withValues(alpha: 0.35),
            ),
          ),
          child: Icon(
            icon,
            color: AppColors.cardFace,
            size: AppIconSize.sm,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// نهاية الدور
// ---------------------------------------------------------------------------

class _TurnEndView extends StatelessWidget {
  const _TurnEndView({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScoreBoard(
            teamNames: c.settings.teamNames,
            scores: c.scores,
            currentTeam: c.currentTeam,
            targetScore: c.settings.targetScore,
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpace.md),
                  QaadaChechiaCompanion(
                    size: 86,
                    mood: c.reachedTarget || c.turnNet >= 0
                        ? QaadaChechiaCompanionMood.celebrate
                        : QaadaChechiaCompanionMood.worried,
                    phrases: const ['نتيجة الدور!', 'يلا اللي بعدو!'],
                    showPhrase: true,
                  ),
                  Text(
                    c.reachedTarget ? 'وصلتو للهدف!' : 'نتيجة الدور',
                    textAlign: TextAlign.center,
                    style: AppType.headline.copyWith(
                      color: c.reachedTarget
                          ? AppColors.success
                          : AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      c.currentTeamName,
                      textAlign: TextAlign.center,
                      style: AppType.title.copyWith(
                        color: _teamColor(c.currentTeam),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Container(
                    padding: AppSpace.card,
                    decoration: BoxDecoration(
                      color: c.reachedTarget
                          ? AppColors.accentGold.withValues(alpha: 0.15)
                          : AppColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(
                        color: c.reachedTarget
                            ? AppColors.accentGold
                            : AppColors.outline,
                        width:
                            c.reachedTarget ? AppStroke.md : AppStroke.hairline,
                      ),
                      boxShadow: c.reachedTarget
                          ? AppShadows.glowGold
                          : AppElevation.level2,
                    ),
                    child: Column(
                      children: [
                        Text(
                          'هذا الدور',
                          style: AppType.label.copyWith(
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                        QaadaCountUp(
                          value: c.turnNet,
                          fromZero: true,
                          signed: true,
                          semanticLabel:
                              'نتيجة الدور ${signedNumber(c.turnNet)}',
                          style: AppType.score.copyWith(
                            color: c.turnNet >= 0
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ),
                        const Divider(height: AppSpace.lg),
                        _StatRow(
                          label: 'صحيح',
                          value: '${c.turnCorrect}',
                          color: AppColors.success,
                        ),
                        const SizedBox(height: AppSpace.xs),
                        _StatRow(
                          label: 'فوّت',
                          value: '${c.turnSkipped}',
                          color: AppColors.danger,
                        ),
                        if (c.turnFouls > 0) ...[
                          const SizedBox(height: AppSpace.xs),
                          _StatRow(
                            label: 'قالها الفريق الآخر',
                            value: '${c.turnFouls}',
                            color: AppColors.danger,
                          ),
                        ],
                        const Divider(height: AppSpace.lg),
                        _StatRow(
                          label: 'مجموع الفريق',
                          value: '${c.scores[c.currentTeam]}',
                          color: _teamColor(c.currentTeam),
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                  if (c.reachedTarget) ...[
                    const SizedBox(height: AppSpace.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpace.sm),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.success),
                      ),
                      child: Text(
                        'الفريق وصل للهدف! شوفو النتيجة النهائية.',
                        textAlign: TextAlign.center,
                        style: AppType.bodyStrong.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          BigButton(
            label: c.reachedTarget ? 'شوف النتيجة' : 'الدور الجاي',
            variant: BigButtonVariant.primary,
            icon: directionalForwardIcon(Directionality.of(context)),
            iconTextDirection: TextDirection.ltr,
            iconPosition: IconPosition.end,
            onPressed: c.continueAfterTurn,
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = (bold ? AppType.title : AppType.bodyStrong).copyWith(
      color: color,
    );
    return QaadaEntrance(
      index: label.length % 4,
      offset: const Offset(0, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          const SizedBox(width: AppSpace.sm),
          Flexible(
            child: QaadaPhaseSwitcher(
              duration: AppMotion.fast,
              slide: const Offset(0, 5),
              child: Text(
                value,
                key: ValueKey<String>(value),
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// نهاية اللعبة: الرابح + تحدّي للخاسرين
// ---------------------------------------------------------------------------

class _GameOverView extends StatefulWidget {
  const _GameOverView({
    required this.controller,
    required this.onRestart,
    required this.onHome,
    required this.hapticsEnabled,
  });

  final GameController controller;
  final VoidCallback onRestart;
  final VoidCallback onHome;
  final bool hapticsEnabled;

  @override
  State<_GameOverView> createState() => _GameOverViewState();
}

class _GameOverViewState extends State<_GameOverView> {
  Timer? _winHapticTimer;

  @override
  void initState() {
    super.initState();
    if (widget.hapticsEnabled) {
      HapticFeedback.mediumImpact().catchError((Object _) {});
      _winHapticTimer = Timer(AppMotion.winHapticSpacing, () {
        if (mounted && widget.hapticsEnabled) {
          HapticFeedback.mediumImpact().catchError((Object _) {});
        }
      });
    }
  }

  @override
  void dispose() {
    _winHapticTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final winner = c.winner ?? 0;
    final losers = <String>[
      for (var i = 0; i < c.teamCount; i++)
        if (i != winner) c.settings.teamNames[i],
    ];

    return Padding(
      padding: _pagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: AppSpace.sm),
                  const Center(
                    child: QaadaChechiaCompanion(
                      size: 150,
                      mood: QaadaChechiaCompanionMood.celebrate,
                      phrases: ['مبروك!', 'اللمّة ربحت!', 'دور آخر؟'],
                      showPhrase: true,
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  Text(
                    'مبروك للفريق',
                    textAlign: TextAlign.center,
                    style: AppType.title.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      c.settings.teamNames[winner],
                      textAlign: TextAlign.center,
                      style: AppType.teamName.copyWith(
                        color: _teamColor(winner),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  ScoreBoard(
                    teamNames: c.settings.teamNames,
                    scores: c.scores,
                    currentTeam: winner,
                    targetScore: c.settings.targetScore,
                  ),
                  const SizedBox(height: AppSpace.xl),
                  QaadaPhaseSwitcher(
                    duration: AppMotion.phase,
                    slide: const Offset(0, 16),
                    child: _DareCard(
                      key: ValueKey<String>(c.dare),
                      losers: losers.join(' و '),
                      dare: c.dare,
                      onReroll: c.rerollDare,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          BigButton(
            label: 'عاود العب',
            variant: BigButtonVariant.gold,
            icon: Icons.replay_rounded,
            iconPosition: IconPosition.start,
            onPressed: widget.onRestart,
          ),
          const SizedBox(height: AppSpace.sm),
          BigButton(
            label: 'ارجع للرئيسية',
            variant: BigButtonVariant.ghost,
            icon: Icons.home_rounded,
            iconPosition: IconPosition.start,
            onPressed: widget.onHome,
          ),
        ],
      ),
    );
  }
}

class _DareCard extends StatelessWidget {
  const _DareCard({
    super.key,
    required this.losers,
    required this.dare,
    required this.onReroll,
  });

  final String losers;
  final String dare;
  final VoidCallback onReroll;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _TicketClipper(),
      child: Container(
        padding: AppSpace.card,
        decoration: BoxDecoration(
          color: AppColors.accentGold.withValues(alpha: 0.18),
          border: Border.all(color: AppColors.accentGold, width: AppStroke.md),
        ),
        child: Column(
          children: [
            Text(
              'تحدّي للخاسرين: $losers',
              textAlign: TextAlign.center,
              style: AppType.bodyStrong.copyWith(
                color: AppColors.primaryDeep,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Text(
              dare,
              textAlign: TextAlign.center,
              style: AppType.title.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: AppSpace.xs),
            QaadaPressable(
              haptic: true,
              child: TextButton.icon(
                onPressed: onReroll,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('تحدّي آخر'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const tooth = 8.0;
    final path = Path()..moveTo(0, tooth);
    for (var x = tooth; x < size.width; x += tooth * 2) {
      path.lineTo(x, 0);
      path.lineTo(x + tooth, tooth);
    }
    path.lineTo(size.width, tooth);
    path.lineTo(size.width, size.height - tooth);
    for (var x = size.width - tooth; x > 0; x -= tooth * 2) {
      path.lineTo(x, size.height);
      path.lineTo(x - tooth, size.height - tooth);
    }
    path
      ..lineTo(0, size.height - tooth)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant _TicketClipper oldClipper) => false;
}

/// هدف البلاغ للكارت الحالي. «على جبينك» سرّي: النص ما يتخزّنش
/// وما يظهرش في الورقة، كان معرّف الكارت. في الباقي، النص المتخزّن
/// يشمل الممنوعات/الجواب، أما المعروض في الورقة هو الكارت برك.
CardReportTarget _reportTarget(
  GameController c,
  GameCard card,
  CardPack? pack,
) {
  final gameId = pack?.id ?? c.settings.mode.name;
  final gameTitle = pack?.name ?? c.settings.mode.label;
  final context = [
    c.settings.mode.label,
    if (card.instruction != null) card.instruction!,
  ].join(' · ');
  if (c.isForehead) {
    return CardReportTarget.secret(
      gameId: gameId,
      gameTitle: gameTitle,
      cardText: card.text,
      context: context,
    );
  }
  final stored = [
    card.text,
    if (card.forbidden.isNotEmpty) 'ممنوع: ${card.forbidden.join('، ')}',
    if (card.answer != null) 'الجواب: ${card.answer}',
  ].join('\n');
  return CardReportTarget.public(
    gameId: gameId,
    gameTitle: gameTitle,
    cardText: stored,
    previewText: card.text,
    context: context,
  );
}
