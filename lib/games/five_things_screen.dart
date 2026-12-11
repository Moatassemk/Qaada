import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';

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
      if (success) _success++;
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const Icon(Icons.looks_5_rounded, size: 72, color: AppColors.gold),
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
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: Center(
            child: Text(
              '$_success / $_round',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
      ],
      child: Column(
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
                    Text(
                      _category,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        height: 1.3,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      '$_left',
                      style: TextStyle(
                        fontSize: 72,
                        fontWeight: FontWeight.w900,
                        color: _left <= 3 ? AppColors.red : AppColors.blue,
                      ),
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
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.red,
                      side: const BorderSide(color: AppColors.red, width: 2),
                    ),
                    onPressed: () => _finish(false),
                    child: const Text('فوتو'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.green,
                    ),
                    onPressed: () => _finish(true),
                    child: const Text('قالو 5'),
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
    );
  }
}
