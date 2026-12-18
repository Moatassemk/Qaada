import 'dart:async';

import '../flutter_material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../game_controller.dart';
import '../audio/game_audio.dart';
import '../data/game_results.dart';
import '../data/game_rules.dart';
import '../models.dart';
import '../settings_controller.dart';
import '../theme.dart';
import '../utils.dart';
import '../utils/feedback.dart';
import '../utils/result_share.dart';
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
import 'game_rules_sheet.dart' show InGameHelpButton;

part 'game_screen_ready.dart';
part 'game_screen_playing.dart';
part 'game_screen_over.dart';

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
  GameController? _recordedController;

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
      _recordRound(controller);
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

  String _gameId(GameController c) {
    final explicit = c.settings.gameId;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    if (c.isForehead) return 'forehead';
    return switch (c.settings.mode) {
      ChallengeMode.taboo => 'taboo',
      ChallengeMode.charades => 'charades',
      ChallengeMode.mixed => 'taboo',
    };
  }

  String _gameTitle(GameController c) {
    final explicit = c.settings.gameTitle;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return gameRuleFor(id: _gameId(c)).title;
  }

  ResultShareData _shareData(GameController c) {
    final winner = c.winner;
    final winnerName = winner == null ? null : c.settings.teamNames[winner];
    return ResultShareData(
      gameTitle: _gameTitle(c),
      headline: winnerName != null ? 'مبروك للفريق' : 'نتيجة الجولة',
      winnerName: winnerName,
      scores: [
        for (var i = 0; i < c.teamCount; i++)
          (c.settings.teamNames[i], c.scores[i]),
      ],
      detail: 'الهدف ${c.settings.targetScore} نقطة',
      playedAt: DateTime.now(),
    );
  }

  Future<void> _recordRound(GameController controller) async {
    if (_recordedController == controller || controller.winner == null) return;
    _recordedController = controller;
    final winner = controller.winner!;
    final winnerName = controller.settings.teamNames[winner];
    final topScore = controller.scores.isEmpty
        ? 0
        : controller.scores.reduce((a, b) => a > b ? a : b);
    final summary = '$winnerName ربح · ${controller.scores.join('–')}';
    final unlocked = await GameResults.instance.record(
      gameId: _gameId(controller),
      gameTitle: _gameTitle(controller),
      summary: summary,
      score: topScore,
      won: true,
      teams: controller.settings.teamNames,
      scores: controller.scores,
      winnerName: winnerName,
      detail: 'الهدف ${controller.settings.targetScore} نقطة',
    );
    if (!mounted || unlocked.isEmpty) return;
    final titles = [
      for (final id in unlocked)
        for (final achievement in achievementDefinitions)
          if (achievement.id == id) achievement.title,
    ];
    if (titles.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('إنجاز جديد: ${titles.join('، ')}')),
    );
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
          shareData: _shareData(c),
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
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            top: 2,
                            end: 6,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              InGameHelpButton(
                                gameId: _gameId(c),
                                title: _gameTitle(c),
                                foreground: night
                                    ? AppColors.cardFace
                                    : AppColors.primary,
                                background: night
                                    ? AppColors.cardFace.withValues(alpha: 0.10)
                                    : AppColors.surfaceRaised,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? AppMotion.instant
                                : AppMotion.pageTransition,
                            transitionBuilder: (child, animation) =>
                                AnimatedBuilder(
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
                      ],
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
