import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../game_controller.dart';
import '../audio/game_audio.dart';
import '../data/cards.dart' show isStandaloneGamePack;
import '../data/game_results.dart';
import '../models.dart';
import '../settings_controller.dart';
import '../theme.dart';
import '../utils.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/game_rules_help.dart';
import '../widgets/pulsing_timer.dart';
import '../widgets/score_pop.dart';
import '../widgets/scoreboard.dart';
import '../widgets/share_result_button.dart';
import '../games/game_ui.dart';
import '../widgets/animated_background.dart';
import '../widgets/card_face.dart';
import '../widgets/fun_motion.dart';
import '../widgets/qaada_arch.dart';
import '../reporting/card_report.dart';
import '../widgets/report_card_button.dart';

part 'game_screen_views.dart';

const EdgeInsetsGeometry _pagePadding = AppSpace.page;

Color _teamColor(int index) => AppTeams.color(index);

// Mockup gameplay is cream, not night: deep readable tints on cream.
const Color _checkLight = AppColors.success;
const Color _skipLight = AppColors.danger;

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.settings,
    this.title = 'ما تقولهاش',
  });

  final GameSettings settings;
  final String title;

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
          gameTitle: widget.title,
          onExit: _confirmExit,
          onCorrect: () => _playAudio(GameCue.success),
          onSkipped: () => _playAudio(GameCue.skip),
        ),
      GamePhase.turnEnd => _TurnEndView(controller: c),
      GamePhase.gameOver => _GameOverView(
          controller: c,
          gameTitle: widget.title,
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
          // Cream gameplay like the approved mockup; night is loup-only.
          return Stack(
            children: [
              Scaffold(
                backgroundColor: AppColors.surface,
                body: AnimatedBackground(
                  gradient: AppGradients.surface,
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
    final title = pack != null && isStandaloneGamePack(pack!)
        ? pack!.name
        : (isTaboo ? 'ما تقولهاش!' : 'مثّل!');
    final body = pack?.instruction ??
        (isTaboo
            ? 'اشرح الكلمة من غير الكلمات الممنوعة.'
            : 'مثّل الموقف من غير ما تحكي.');
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return QaadaEntrance(
      child: SizedBox(
        height: (196 + (scale - 1) * 48).clamp(196.0, 260.0),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.35,
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 14, 18, 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.outline),
              boxShadow: AppElevation.level1,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                QaadaPulse(
                  maxScale: 1.06,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isTaboo
                          ? Icons.record_voice_over_rounded
                          : Icons.theater_comedy_rounded,
                      color: accent,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppType.sectionTitle.copyWith(
                    fontSize: 22,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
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
  final bool showAnswer;
  const _FlipCardWrapper({
    super.key,
    required this.card,
    required this.pack,
    this.showAnswer = false,
  });

  @override
  Widget build(BuildContext context) {
    return CardFace(card: card, pack: pack, showAnswer: showAnswer);
  }
}

class _PlayingView extends StatefulWidget {
  const _PlayingView({
    required this.controller,
    required this.gameTitle,
    required this.onExit,
    required this.onCorrect,
    required this.onSkipped,
  });

  final GameController controller;
  final String gameTitle;
  final VoidCallback onExit;
  final VoidCallback onCorrect;
  final VoidCallback onSkipped;

  @override
  State<_PlayingView> createState() => _PlayingViewState();
}

class _PlayingViewState extends State<_PlayingView>
    with WidgetsBindingObserver {
  double _cardExitOffset = -24;
  bool _cardSwitcherPrimed = false;
  int _scorePopSerial = 0;
  String _scorePopLabel = '+1';
  Color _scorePopColor = AppColors.success;
  Timer? _undoTimer;
  bool _undoVisible = false;
  String _undoLabel = '';
  bool _paused = false;
  bool _answerVisible = false;
  int _answerCardSerial = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _cardSwitcherPrimed = true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      if (mounted && !_paused && widget.controller.phase == GamePhase.playing) {
        widget.controller.pauseTimer();
        setState(() => _paused = true);
      }
    }
  }

  void _pause() {
    if (_paused) return;
    widget.controller.pauseTimer();
    setState(() => _paused = true);
  }

  void _resume() {
    if (!_paused) return;
    widget.controller.resumeTimer();
    setState(() => _paused = false);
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
    WidgetsBinding.instance.removeObserver(this);
    _undoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final card = c.currentCard;
    final total = c.settings.turnSeconds;
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 700 || size.width < 370;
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
    final hasAnswer = card != null && (card.answer?.isNotEmpty ?? false);
    final answerVisible = _answerVisible && _answerCardSerial == c.cardSerial;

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
                      size: 36,
                      mood: c.secondsLeft <= 10
                          ? QaadaChechiaCompanionMood.worried
                          : QaadaChechiaCompanionMood.thinking,
                      phrases: const ['بسرعة!', 'ركّز!', 'يلا!'],
                    ),
                    const SizedBox(width: 2),
                    _CountChip(
                      icon: Icons.check_rounded,
                      value: c.turnCorrect,
                      color: _checkLight,
                      semanticLabel: 'صحيح ${c.turnCorrect}',
                    ),
                    const SizedBox(width: 2),
                    _CountChip(
                      icon: Icons.close_rounded,
                      value: c.turnSkipped,
                      color: _skipLight,
                      semanticLabel: 'فوّت ${c.turnSkipped}',
                    ),
                    const SizedBox(width: 2),
                    _RoundOutlineButton(
                      icon: Icons.pause_rounded,
                      tooltip: 'استراحة',
                      onTap: _pause,
                    ),
                    const SizedBox(width: 2),
                    _RoundOutlineButton(
                      icon: Icons.close_rounded,
                      tooltip: 'خروج',
                      onTap: widget.onExit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              QaadaArch(
                height: compact ? 116 : 150,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Semantics(
                      label: 'باقي ${c.secondsLeft} ثانية',
                      liveRegion: c.secondsLeft == 10 || c.secondsLeft == 5,
                      child: ExcludeSemantics(
                        child: PulsingTimer(
                          active: c.secondsLeft <= 10,
                          child: Text(
                            '${c.secondsLeft}',
                            style: AppType.countdown.copyWith(
                              fontSize: compact ? 38 : 44,
                              height: 1,
                              color: c.secondsLeft <= 10
                                  ? _skipLight
                                  : AppColors.primaryDeep,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.md),
                    SizedBox(
                      width: compact ? 120 : 150,
                      child: QaadaAnimatedProgress(
                        value: total == 0 ? 0 : c.secondsLeft / total,
                        minHeight: 8,
                        urgent: c.secondsLeft <= 10,
                        color: c.secondsLeft <= 10
                            ? _skipLight
                            : AppColors.accentGold,
                        backgroundColor:
                            AppColors.primaryDeep.withValues(alpha: 0.18),
                      ),
                    ),
                  ],
                ),
              ),
              if (card != null)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: ReportCardButton(
                    target: _reportTarget(c, card, cardPack),
                    color: AppColors.primaryDeep,
                    onSheetOpen: c.pauseTimer,
                    onSheetClose: c.resumeTimer,
                  ),
                ),
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: Row(
                  children: [
                    const Spacer(),
                    if (hasAnswer)
                      QaadaPressable(
                        haptic: true,
                        child: TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _answerVisible = !answerVisible;
                              _answerCardSerial = c.cardSerial;
                            });
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryDeep,
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.xs,
                            ),
                            minimumSize: const Size(0, 44),
                            textStyle: AppType.label.copyWith(
                              color: AppColors.primaryDeep,
                              fontSize: 12,
                            ),
                          ),
                          icon: Icon(
                            answerVisible
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            size: 14,
                          ),
                          label: Text(
                            answerVisible ? 'خبّي الجواب' : 'ورّي الجواب',
                          ),
                        ),
                      ),
                    GameRulesHelpButton(
                      title: widget.gameTitle,
                      color: AppColors.primaryDeep,
                    ),
                    if (card != null && card.forbidden.isNotEmpty)
                      QaadaPressable(
                        haptic: true,
                        child: TextButton.icon(
                          onPressed: _markFoul,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpace.xs,
                            ),
                            minimumSize: const Size(0, 44),
                            textStyle: AppType.label.copyWith(
                              color: AppColors.danger,
                              fontSize: 12,
                            ),
                          ),
                          icon: const Icon(Icons.gavel_rounded, size: 14),
                          label: const Text('قالها!'),
                        ),
                      ),
                  ],
                ),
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
                                showAnswer: answerVisible,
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
                      QaadaChoiceChip(
                        label: 'تخمين أخير ×2',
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
                              AppColors.danger.withValues(alpha: 0.08),
                          side: const BorderSide(
                            color: _skipLight,
                            width: 1.5,
                          ),
                          minimumSize: const Size(0, 64),
                          textStyle: AppType.button.copyWith(color: _skipLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: _markSkipped,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              directionalSkipIcon(Directionality.of(context)),
                              size: 20,
                              textDirection: TextDirection.ltr,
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
                          height: 64,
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
        if (_paused)
          Positioned.fill(
            child: _PauseOverlay(
              onResume: _resume,
              onExit: widget.onExit,
            ),
          ),
      ],
    );
  }
}
