import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';

final Random _random = Random();

/// قول 5 حاجات: فئة و10 ثواني.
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
  Timer? _timer;

  void _start() {
    _started = true;
    _round = 0;
    _success = 0;
    _newCard();
  }

  void _newCard() {
    _timer?.cancel();
    var index = _random.nextInt(fiveThings.length);
    while (index == _lastIndex) {
      index = _random.nextInt(fiveThings.length);
    }
    _lastIndex = index;
    _category = fiveThings[index];
    _left = 10;
    _done = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        _buzz();
        setState(() {
          _left = 0;
          _done = true;
        });
      } else {
        setState(() => _left--);
      }
    });
  }

  void _finish(bool success) {
    _timer?.cancel();
    setState(() {
      _round++;
      _lastSuccess = success;
      if (success) {
        _success++;
        _successSerial++;
      }
      _done = true;
      _left = 0;
    });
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
        title: 'قول 5 حاجات',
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
              'الفريق يقول 5 حاجات من الفئة قبل ما يخلص الوقت. '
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
      title: 'قول 5 حاجات',
      companionMood: _done
          ? (_lastSuccess
              ? QaadaChechiaCompanionMood.celebrate
              : QaadaChechiaCompanionMood.worried)
          : (_left <= 3
              ? QaadaChechiaCompanionMood.worried
              : QaadaChechiaCompanionMood.thinking),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: Center(
            child: QaadaPhaseSwitcher(
              duration: AppMotion.fast,
              slide: const Offset(0, 5),
              child: Text(
                '$_success / $_round',
                key: ValueKey<String>('$_success/$_round'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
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
                            child: Text(
                              '$_left',
                              key: ValueKey<int>(_left),
                              style: TextStyle(
                                fontSize: 72,
                                fontWeight: FontWeight.w900,
                                color:
                                    _left <= 3 ? AppColors.red : AppColors.blue,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        QaadaAnimatedProgress(
                          value: _left / 10,
                          urgent: !_done && _left <= 3,
                          color: _left <= 3 ? AppColors.red : AppColors.blue,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _done ? 'وقت خلص' : 'ثانية',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (!_done) ...[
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
              ] else
                BigButton(
                  label: 'فئة جديدة',
                  onPressed: () => setState(_newCard),
                ),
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
