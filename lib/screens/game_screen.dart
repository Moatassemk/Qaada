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
import '../widgets/zellij_pattern.dart';
import '../games/game_ui.dart';
import '../widgets/card_face.dart';

const EdgeInsetsGeometry _pagePadding = AppSpace.page;

Color _teamColor(int index) => AppTeams.color(index);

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
    final leave = await showDialog<bool>(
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
          onCorrect: () => _playAudio(GameCue.success),
          onSkipped: () => _playAudio(GameCue.skip),
        ),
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
          return Stack(
            children: [
              Scaffold(
                appBar: AppBar(
                  automaticallyImplyLeading: false,
                  leading: IconButton(
                    tooltip: 'خروج',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _confirmExit,
                  ),
                  title: Text('الهدف: ${c.settings.targetScore} نقطة'),
                ),
                body: SafeArea(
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
                            AppMotion.pageSlideDistance * (1 - animation.value),
                          ),
                          child: child,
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
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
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
                            Text(
                              'دور',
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
                label: _countdown == null ? 'يلّا نبداو!' : 'استعدّو',
                variant: BigButtonVariant.gold,
                icon: Icons.play_arrow_rounded,
                iconPosition: IconPosition.start,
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'استعدّو',
                        style: AppType.title.copyWith(
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                      AnimatedSwitcher(
                        duration: disableAnimations
                            ? AppMotion.instant
                            : AppMotion.countdownScale,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.55, end: 1).animate(
                              CurvedAnimation(
                                parent: animation,
                                curve: AppMotion.expressive,
                              ),
                            ),
                            child: child,
                          ),
                        ),
                        child: Text(
                          '$countdown',
                          key: ValueKey<int>(countdown),
                          style: AppType.countdown.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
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
    final accent = isTaboo ? AppColors.cardTaboo : AppColors.accentGold;
    final title = isTaboo ? 'ما تقولهاش!' : 'مثّل!';
    final body = pack?.instruction ??
        (isTaboo
            ? 'اشرح الكلمة من غير الكلمات الممنوعة.'
            : 'مثّل الموقف من غير ما تحكي.');
    return Container(
      padding: AppSpace.card,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: accent, width: AppStroke.md),
      ),
      child: Row(
        children: [
          Icon(
            isTaboo
                ? Icons.record_voice_over_rounded
                : Icons.theater_comedy_rounded,
            size: AppIconSize.lg,
            color: accent,
          ),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.title.copyWith(color: AppColors.onSurface),
                ),
                if (pack != null) ...[
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    pack!.name,
                    style: AppType.label.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.xs),
                Text(
                  body,
                  style: AppType.body.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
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
          const SizedBox(height: AppSpace.xl),
          // Animated countdown number with scale + color pulse
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.5, end: 1.0),
            duration: context.motionDuration(AppMotion.countdownScale),
            curve: AppMotion.expressive,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Text(
              '${c.countdown}',
              textAlign: TextAlign.center,
              style: AppType.countdown.copyWith(
                color: AppColors.primary,
                shadows: [
                  Shadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'الدور يبدا توّا…',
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
    required this.onCorrect,
    required this.onSkipped,
  });

  final GameController controller;
  final VoidCallback onCorrect;
  final VoidCallback onSkipped;

  @override
  State<_PlayingView> createState() => _PlayingViewState();
}

class _PlayingViewState extends State<_PlayingView> {
  double _cardExitOffset = -24;
  bool _cardSwitcherPrimed = false;
  int _scorePopSerial = 0;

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
    });
    widget.onCorrect();
    widget.controller.markCorrect();
  }

  void _markSkipped() {
    setState(() => _cardExitOffset = AppMotion.cardSwapSlideDistance);
    widget.onSkipped();
    widget.controller.markSkipped();
  }

  void _markFoul() {
    setState(() => _cardExitOffset = 24);
    widget.controller.markFoul();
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
        const Positioned.fill(
          child: ZellijPattern(
            primaryColor: AppColors.primaryDeep,
            secondaryColor: AppColors.accentGold,
            opacity: 0.04,
            tileSize: 96,
          ),
        ),
        Padding(
          padding: _pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1,
                      child: Row(
                        children: [
                          Semantics(
                            label: 'باقي ${c.secondsLeft} ثانية',
                            liveRegion:
                                c.secondsLeft == 10 || c.secondsLeft == 5,
                            child: ExcludeSemantics(
                              child: PulsingTimer(
                                active: c.secondsLeft <= 10,
                                child: Text(
                                  '${c.secondsLeft}',
                                  style: AppType.countdown.copyWith(
                                    fontSize: 44,
                                    height: 1,
                                    color: c.secondsLeft <= 10
                                        ? AppColors.danger
                                        : AppColors.primaryDeep,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Text(
                            'ث',
                            style: AppType.bodyStrong.copyWith(
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _Tally(
                            icon: Icons.check_rounded,
                            value: c.turnCorrect,
                            color: AppColors.success,
                            label: 'صحيح ${c.turnCorrect}',
                            compact: true,
                          ),
                          const SizedBox(width: AppSpace.sm),
                          _Tally(
                            icon: Icons.close_rounded,
                            value: c.turnSkipped,
                            color: AppColors.danger,
                            label: 'فوّت ${c.turnSkipped}',
                            compact: true,
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: _markFoul,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          visualDensity: VisualDensity.standard,
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpace.xs,
                          ),
                          minimumSize: const Size(0, 48),
                          textStyle: AppType.label.copyWith(
                            color: AppColors.danger,
                            fontSize: 13,
                          ),
                        ),
                        icon: const Icon(Icons.gavel_rounded, size: 16),
                        label: const Text('قالها!'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.xs),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : c.secondsLeft / total,
                  minHeight: 4,
                  color: c.secondsLeft <= 10
                      ? AppColors.danger
                      : AppColors.primary,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                ),
              ),
              const SizedBox(height: AppSpace.md),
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
                              final isExiting =
                                  animation.status == AnimationStatus.reverse;
                              final offset = isExiting
                                  ? _cardExitOffset * (1 - progress)
                                  : AppMotion.cardSwapSlideDistance *
                                      (1 - progress);
                              return Opacity(
                                opacity: progress,
                                child: Transform.translate(
                                  offset: Offset(0, offset),
                                  child: child,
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
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(
                          color: AppColors.danger,
                          width: AppStroke.md,
                        ),
                        minimumSize: const Size(0, 64),
                        textStyle: AppType.button,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(
                            Radius.circular(AppRadius.md),
                          ),
                        ),
                      ),
                      onPressed: _markSkipped,
                      icon: Icon(
                        directionalSkipIcon(Directionality.of(context)),
                      ),
                      label: const Text('فوّت'),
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
                          onPressed: _markCorrect,
                        ),
                        if (_scorePopSerial > 0)
                          PositionedDirectional(
                            start: 0,
                            end: 0,
                            top: -AppSpace.xl,
                            child: IgnorePointer(
                              child: ScorePop(
                                key: ValueKey<int>(_scorePopSerial),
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

class _Tally extends StatelessWidget {
  const _Tally({
    required this.icon,
    required this.value,
    required this.color,
    required this.label,
    this.compact = false,
  });

  final IconData icon;
  final int value;
  final Color color;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: compact ? 16 : AppIconSize.md),
            SizedBox(width: compact ? 2 : AppSpace.xs),
            Text(
              '$value',
              style: AppType.tally.copyWith(
                color: color,
                fontSize: compact ? 14 : AppType.tally.fontSize,
              ),
            ),
          ],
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
                        TweenAnimationBuilder<int>(
                          tween: IntTween(begin: 0, end: c.turnNet),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? AppMotion.instant
                              : AppMotion.turnEndCountUp,
                          curve: AppMotion.cardSwapCurve,
                          builder: (context, value, _) => Text(
                            signedNumber(value),
                            style: AppType.score.copyWith(
                              color: c.turnNet >= 0
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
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
                            label: 'قالها الخصم',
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
    return Row(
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
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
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
                  Center(
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        color: AppColors.accentGold.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentGold,
                          width: AppStroke.card,
                        ),
                        boxShadow: AppShadows.glowGold,
                      ),
                      child: Icon(
                        Icons.emoji_events_rounded,
                        size: 72,
                        color: AppColors.accentGold,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.lg),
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
                  _DareCard(
                    losers: losers.join(' و '),
                    dare: c.dare,
                    onReroll: c.rerollDare,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          BigButton(
            label: 'العب مرّة أخرى',
            variant: BigButtonVariant.gold,
            icon: Icons.replay_rounded,
            iconPosition: IconPosition.start,
            onPressed: widget.onRestart,
          ),
          const SizedBox(height: AppSpace.sm),
          BigButton(
            label: 'القائمة الرئيسية',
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
            TextButton.icon(
              onPressed: onReroll,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('تحدّي آخر'),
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
