import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/party_content.dart';
import '../theme.dart';
import '../utils/feedback.dart';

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
    _delay?.cancel();
    setState(() {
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
    } else if (_waiting) {
      _delay?.cancel();
      setState(() {
        _winner = 1 - player;
        _waiting = false;
        _falseStart = true;
        _scores[1 - player]++;
      });
      playHaptic(HapticFeedback.heavyImpact);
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

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'خروج',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                  const Spacer(),
                  Text(
                    '${_scores[0]} — ${_scores[1]}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  _Zone(
                    label: 'لاعب 1',
                    color: AppColors.red,
                    onTap: () => _tap(0),
                    highlight: _winner == 0,
                  ),
                  _Zone(
                    label: 'لاعب 2',
                    color: AppColors.gold,
                    onTap: () => _tap(1),
                    highlight: _winner == 1,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    _go
                        ? 'اضغطو توا! ${_taps[0]} — ${_taps[1]}'
                        : _winner != null
                            ? '${_falseStart ? 'ضغط بكري! ' : ''}لاعب ${_winner! + 1} ربح'
                            : _waiting
                                ? _prompt.instruction
                                : _prompt.instruction,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: _winner != null ? 30 : 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: AppColors.ink,
                      ),
                      onPressed: _waiting || _go ? null : _startRound,
                      child: const Text('دور جديد'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Zone extends StatelessWidget {
  const _Zone({
    required this.label,
    required this.color,
    required this.onTap,
    required this.highlight,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: highlight ? 1 : 0.35),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color, width: 3),
          ),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
