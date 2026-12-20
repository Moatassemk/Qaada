import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/game_results.dart';
import '../data/party_content.dart';
import '../theme.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';
import '../widgets/zellij_pattern.dart';
import '../widgets/game_rules_help.dart';

final Random _random = Random();

/// ريفلكس: الشاشة تولّي خضراء، وأسرع واحد يضغط يربح.
class ReflexScreen extends StatefulWidget {
  const ReflexScreen({super.key});

  @override
  State<ReflexScreen> createState() => _ReflexScreenState();
}

class _ReflexScreenState extends State<ReflexScreen> {
  bool _waiting = false;
  bool _go = false;
  int? _winner;
  bool _falseStart = false;
  ReflexPrompt _prompt = reflexPrompts.first;
  final List<int> _taps = [0, 0];
  final List<int> _scores = [0, 0];
  Timer? _delay;
  int _roundSerial = 0;
  int _falseStartSerial = 0;
  static const _target = 5;
  bool get _suddenDeath =>
      _scores[0] == _target - 1 && _scores[1] == _target - 1;
  bool get _matchOver => _scores.any((score) => score >= _target);
  bool _recordedMatch = false;

  void _maybeRecordMatch() {
    if (_recordedMatch || !_matchOver) return;
    _recordedMatch = true;
    final winner = _scores[0] >= _target ? 0 : 1;
    unawaited(
      recordGameResult(
        game: 'ردّ الفعل',
        teams: const ['لاعب 1', 'لاعب 2'],
        scores: List<int>.of(_scores),
        winner: 'لاعب ${winner + 1}',
        detail: '${_scores[0]} — ${_scores[1]}',
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable().catchError((Object _) {});
  }

  Color get _targetColor => switch (_prompt.targetColorName) {
        'الأحمر' => AppColors.red,
        'الأزرق' => AppColors.blue,
        'الأصفر' => AppColors.gold,
        'البنفسجي' => const Color(0xFF7B3FA0),
        'البرتقالي' => const Color(0xFFE67E22),
        _ => AppColors.green,
      };

  void _startRound() {
    if (_matchOver) {
      _recordedMatch = false;
      _scores[0] = 0;
      _scores[1] = 0;
    }
    _delay?.cancel();
    setState(() {
      _roundSerial++;
      _prompt = reflexPrompts[_random.nextInt(reflexPrompts.length)];
      _taps[0] = 0;
      _taps[1] = 0;
      _waiting = true;
      _go = false;
      _winner = null;
      _falseStart = false;
    });
    _delay = Timer(
      Duration(milliseconds: 2000 + _random.nextInt(3500)),
      () {
        if (!mounted) return;
        setState(() {
          _waiting = false;
          _go = true;
        });
        playHaptic(HapticFeedback.heavyImpact);
        playClick();
      },
    );
  }

  void _tap(int player) {
    if (_winner != null) return;
    if (_go) {
      _taps[player]++;
      if (_taps[player] < _prompt.taps) {
        playHaptic(HapticFeedback.selectionClick);
        setState(() {});
        return;
      }
      setState(() {
        _winner = player;
        _go = false;
        _scores[player]++;
      });
      playHaptic(HapticFeedback.mediumImpact);
      _maybeRecordMatch();
    } else if (_waiting) {
      _delay?.cancel();
      setState(() {
        _falseStartSerial++;
        _winner = 1 - player;
        _waiting = false;
        _falseStart = true;
        _scores[1 - player]++;
      });
      playHaptic(HapticFeedback.heavyImpact);
      _maybeRecordMatch();
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final background = _go ? _targetColor : AppColors.deepBlue;
    final foreground = onColor(background);

    return Scaffold(
      backgroundColor: background,
      body: AnimatedContainer(
        duration: qaadaReduceMotion(context) ? Duration.zero : AppMotion.fast,
        curve: Curves.easeOutCubic,
        color: background,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: ZellijPattern(
                    primaryColor: Colors.white,
                    secondaryColor: AppColors.accentGold,
                    opacity: _go ? 0.10 : 0.18,
                    tileSize: 72,
                  ),
                ),
              ),
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
                    child: Row(
                      children: [
                        QaadaPressable(
                          haptic: true,
                          child: IconButton(
                            tooltip: 'خروج',
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded,
                                color: Colors.white),
                          ),
                        ),
                        const Spacer(),
                        QaadaPhaseSwitcher(
                          duration: AppMotion.fast,
                          slide: const Offset(0, 6),
                          child: Text(
                            '${_scores[0]} — ${_scores[1]}${_suddenDeath ? ' · موت مفاجئ!' : ''}',
                            key:
                                ValueKey<String>('${_scores[0]}-${_scores[1]}'),
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: foreground,
                            ),
                          ),
                        ),
                        const Spacer(),
                        GameRulesHelpButton(
                          title: 'ردّ الفعل',
                          color: foreground,
                        ),
                        const SizedBox(width: 4),
                        const QaadaChechiaCompanion(
                          size: 48,
                          mood: QaadaChechiaCompanionMood.worried,
                          phrases: ['استنى…', 'ركّز!', 'توّة!'],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: QaadaShake(
                      trigger: _falseStartSerial,
                      child: Row(
                        children: [
                          _Zone(
                            label: 'لاعب 1',
                            color: AppColors.red,
                            foreground: onColor(Color.alphaBlend(
                              AppColors.red.withValues(
                                alpha: _winner == 0 ? 1 : 0.35,
                              ),
                              background,
                            )),
                            onTap: () => _tap(0),
                            highlight: _winner == 0,
                          ),
                          _Zone(
                            label: 'لاعب 2',
                            color: AppColors.gold,
                            foreground: onColor(Color.alphaBlend(
                              AppColors.gold.withValues(
                                alpha: _winner == 1 ? 1 : 0.35,
                              ),
                              background,
                            )),
                            onTap: () => _tap(1),
                            highlight: _winner == 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        QaadaPhaseSwitcher(
                          duration: AppMotion.phase,
                          slide: const Offset(0, 12),
                          child: Text(
                            _go
                                ? 'اضغطو توّة! ${_taps[0]} — ${_taps[1]}'
                                : _winner != null
                                    ? '${_falseStart ? 'ضغط قبل الوقت! ' : ''}لاعب ${_winner! + 1} ربح'
                                    : _waiting
                                        ? _prompt.instruction
                                        : _prompt.instruction,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: _winner != null ? 30 : 24,
                              fontWeight: FontWeight.w900,
                              color: foreground,
                            ),
                            key: ValueKey<String>(
                              '$_go-$_winner-$_waiting-${_taps[0]}-${_taps[1]}',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: QaadaPressable(
                            enabled: !_waiting && !_go,
                            haptic: true,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.gold,
                                foregroundColor: AppColors.ink,
                              ),
                              onPressed: _waiting || _go ? null : _startRound,
                              child:
                                  Text(_matchOver ? 'ماتش جديد' : 'دور جديد'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (_winner != null && !_falseStart)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ConfettiBurst(
                      trigger: true,
                      burstId: _roundSerial,
                      particleCount: 34,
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

class _Zone extends StatelessWidget {
  const _Zone({
    required this.label,
    required this.color,
    required this.foreground,
    required this.onTap,
    required this.highlight,
  });

  final String label;
  final Color color;
  final Color foreground;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedScale(
          scale: highlight && !qaadaReduceMotion(context) ? 1.035 : 1,
          duration:
              qaadaReduceMotion(context) ? Duration.zero : AppMotion.phase,
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration:
                qaadaReduceMotion(context) ? Duration.zero : AppMotion.fast,
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: highlight ? 1 : 0.35),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: color, width: 3),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QaadaPulse(
                    active: highlight,
                    maxScale: 1.16,
                    child: Icon(
                      highlight
                          ? Icons.emoji_events_rounded
                          : Icons.touch_app_rounded,
                      color: foreground,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
