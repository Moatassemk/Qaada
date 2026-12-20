import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/game_stats.dart';
import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';
import '../reporting/card_report.dart';
import '../widgets/report_card_button.dart';

final Random _random = Random();

/// خمسة حوايج: فئة و10 ثواني.
class FiveThingsScreen extends StatefulWidget {
  const FiveThingsScreen({super.key});

  @override
  State<FiveThingsScreen> createState() => _FiveThingsScreenState();
}

class _FiveThingsScreenState extends State<FiveThingsScreen> {
  bool _started = false;
  bool _done = false;
  String _category = fiveThings.first;
  int _left = 10;
  int _success = 0;
  int _round = 0;
  int _lastIndex = -1;
  int _successSerial = 0;
  bool _lastSuccess = false;
  bool _challenge = false;
  bool _challengeUsed = false;
  bool _timedOut = false;
  bool _statsRecorded = false;
  int _duration = 10;
  Timer? _timer;

  void _start() {
    setState(() {
      _started = true;
      _round = 0;
      _success = 0;
      _newCard();
    });
  }

  void _newCard() {
    _timer?.cancel();
    var index = _random.nextInt(fiveThings.length);
    while (index == _lastIndex) {
      index = _random.nextInt(fiveThings.length);
    }
    _lastIndex = index;
    _category = fiveThings[index];
    _duration = 10;
    _left = 10;
    _done = false;
    _challenge = false;
    _challengeUsed = false;
    _timedOut = false;
    _statsRecorded = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        _buzz();
        setState(() {
          _left = 0;
          _round++;
          _done = true;
          _timedOut = true;
          _lastSuccess = false;
        });
        _recordRound(false);
      } else {
        setState(() => _left--);
      }
    });
  }

  void _recordRound(bool success) {
    if (_statsRecorded) return;
    _statsRecorded = true;
    unawaited(
      GameStats.recordResult('خمسة حوايج', _success, won: success),
    );
  }

  void _pauseTimer() => _timer?.cancel();

  void _resumeTimer() {
    if (!_started || _done || _challenge || _left <= 0) return;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        _buzz();
        setState(() {
          _left = 0;
          _round++;
          _done = true;
          _timedOut = true;
          _lastSuccess = false;
        });
        _recordRound(false);
      } else {
        setState(() => _left--);
      }
    });
  }

  void _openChallenge() {
    if (_challenge || _challengeUsed) return;
    _timer?.cancel();
    setState(() {
      _challenge = true;
      _challengeUsed = true;
    });
  }

  void _resolveChallenge(bool valid) {
    setState(() {
      _challenge = false;
      if (!valid && _lastSuccess) {
        _success = _success > 0 ? _success - 1 : 0;
        _lastSuccess = false;
        _timedOut = false;
      }
    });
  }

  void _finish(bool success) {
    _timer?.cancel();
    setState(() {
      _round++;
      _lastSuccess = success;
      _timedOut = false;
      if (success) {
        _success++;
        _successSerial++;
      }
      _done = true;
      _left = 0;
    });
    _recordRound(success);
  }

  void _buzz() {
    playHaptic(HapticFeedback.heavyImpact);
    playClick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) {
      return GamePage(
        title: 'خمسة حوايج',
        companionMood: QaadaChechiaCompanionMood.cheer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const QaadaChechiaCompanion(
              size: 112,
              mood: QaadaChechiaCompanionMood.cheer,
              phrases: ['خمسة بسرعة!', 'ما توقفش!'],
              showPhrase: true,
            ),
            const QaadaPulse(
              maxScale: 1.1,
              child:
                  Icon(Icons.looks_5_rounded, size: 56, color: AppColors.gold),
            ),
            const SizedBox(height: 16),
            const Text(
              'فئة و10 ثواني',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            const GameHint(
              'الفريق يقول 5 حوايج من الفئة قبل ما يخلص الوقت. '
              'كل فئة ناجحة = نقطة.',
            ),
            const Spacer(),
            BigButton(
              label: 'ابدا',
              onPressed: _start,
              icon: Icons.play_arrow_rounded,
            ),
          ],
        ),
      );
    }

    return GamePage(
      title: 'خمسة حوايج',
      companionMood: _done
          ? (_lastSuccess
              ? QaadaChechiaCompanionMood.celebrate
              : QaadaChechiaCompanionMood.worried)
          : (_left <= 3
              ? QaadaChechiaCompanionMood.worried
              : QaadaChechiaCompanionMood.thinking),
      actions: [
        ReportCardButton(
          target: CardReportTarget.public(
            gameId: 'five_things',
            gameTitle: 'خمسة حوايج',
            cardText: _category,
          ),
          onSheetOpen: _pauseTimer,
          onSheetClose: _resumeTimer,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: Center(
            child: QaadaPhaseSwitcher(
              duration: AppMotion.fast,
              slide: const Offset(0, 5),
              child: Text(
                '✓ $_success / $_round',
                key: ValueKey<String>('$_success/$_round'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.surfaceRaised,
                ),
              ),
            ),
          ),
        ),
      ],
      child: Stack(
        children: [
          Column(
            children: [
              Text(
                'الفئة',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink.withValues(alpha: 0.6),
                ),
              ),
              Expanded(
                child: Center(
                  child: PaperCard(
                    borderColor: _left <= 3 ? AppColors.red : AppColors.gold,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        QaadaPhaseSwitcher(
                          duration: AppMotion.phase,
                          slide: const Offset(0, 16),
                          child: Text(
                            _category,
                            key: ValueKey<String>(_category),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              height: 1.3,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        QaadaPulse(
                          active: !_done && _left <= 3,
                          maxScale: 1.09,
                          child: QaadaPhaseSwitcher(
                            duration: AppMotion.fast,
                            slide: const Offset(0, 8),
                            child: _done && _lastSuccess
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    key: ValueKey<String>('done-ok'),
                                    size: 82,
                                    color: AppColors.green,
                                  )
                                : Text(
                                    '$_left',
                                    key: ValueKey<int>(_left),
                                    style: TextStyle(
                                      fontSize: 72,
                                      fontWeight: FontWeight.w900,
                                      color: _left <= 3
                                          ? AppColors.red
                                          : AppColors.blue,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        QaadaAnimatedProgress(
                          value: _done && _lastSuccess
                              ? 1
                              : (_duration == 0 ? 0 : _left / _duration),
                          urgent: !_done && _left <= 3,
                          color: _done && _lastSuccess
                              ? AppColors.green
                              : (_left <= 3 ? AppColors.red : AppColors.blue),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _done
                              ? (_lastSuccess
                                  ? 'قالو الخمسة! +1 نقطة'
                                  : (_timedOut ? 'وفى الوقت' : 'فوتو'))
                              : 'ثانية',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _done && _lastSuccess
                                ? AppColors.successDeep
                                : AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_challenge) ...[
                const QaadaTurnBanner(
                  text: 'نتحدّاك! الجماعة تصوّت: الإجابة صحيحة؟',
                  icon: Icons.gavel_rounded,
                  color: AppColors.danger,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: BigButton(
                        label: 'غلط',
                        color: AppColors.red,
                        onPressed: () => _resolveChallenge(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BigButton(
                        label: 'صحيحة، كمّل',
                        color: AppColors.green,
                        onPressed: () => _resolveChallenge(true),
                      ),
                    ),
                  ],
                ),
              ] else if (!_done) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: QaadaPressable(
                        haptic: true,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.red,
                            side: const BorderSide(
                                color: AppColors.red, width: 2),
                          ),
                          onPressed: () => _finish(false),
                          child: const Text('فوتو'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 3,
                      child: QaadaPressable(
                        haptic: true,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.green,
                          ),
                          onPressed: () => _finish(true),
                          child: const Text('قالو 5'),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (!_lastSuccess) ...[
                BigButton(
                  label: 'فئة جديدة',
                  onPressed: () => setState(_newCard),
                ),
              ] else ...[
                if (_lastSuccess && !_challengeUsed)
                  TextButton.icon(
                    onPressed: _openChallenge,
                    icon: const Icon(Icons.gavel_rounded),
                    label: const Text('نتحدّاك في إجابة!'),
                  ),
                BigButton(
                  label: 'فئة جديدة',
                  onPressed: () => setState(_newCard),
                ),
              ],
            ],
          ),
          if (_done && _lastSuccess)
            Positioned.fill(
              child: IgnorePointer(
                child: ConfettiBurst(
                  trigger: true,
                  burstId: _successSerial,
                  particleCount: 34,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
