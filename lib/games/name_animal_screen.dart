import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';

final Random _random = Random();

/// إنسان حيوان نبات بلاد: حرف عشوائي و60 ثانية.
class NameAnimalPlantScreen extends StatefulWidget {
  const NameAnimalPlantScreen({super.key});

  @override
  State<NameAnimalPlantScreen> createState() => _NameAnimalPlantScreenState();
}

class _NameAnimalPlantScreenState extends State<NameAnimalPlantScreen> {
  bool _started = false;
  bool _running = false;
  String _letter = 'ب';
  int _left = 60;
  int _round = 1;
  Timer? _timer;

  static const _categories = ['إنسان', 'حيوان', 'نبات', 'بلاد'];

  void _start() {
    _timer?.cancel();
    setState(() {
      _started = true;
      _running = true;
      _left = 60;
      _letter = arabicLetters[_random.nextInt(arabicLetters.length)];
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        _stop();
      } else {
        setState(() => _left--);
      }
    });
  }

  void _stop() {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => _running = false);
    playHaptic(HapticFeedback.heavyImpact);
    playClick();
  }

  void _newRound() {
    _round++;
    _start();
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
        title: 'إنسان حيوان نبات بلاد',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            const Icon(Icons.abc_rounded, size: 76, color: AppColors.blue),
            const SizedBox(height: 14),
            const Text(
              'إنسان حيوان نبات بلاد',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            const GameHint(
              'يطلع حرف، وعندكم 60 ثانية تكتبو فيه كلمة لكل فئة. '
              'كل واحد يقرا جوابو، والنقاط تتحسب بيناتكم.',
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
      title: 'إنسان حيوان نبات بلاد',
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: Center(
            child: Text(
              'اللفة $_round',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
      ],
      child: Column(
        children: [
          Text(
            _running ? '$_left ثانية' : 'وقت خلص',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: _left <= 10 && _running ? AppColors.red : AppColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Center(
              child: PaperCard(
                borderColor: _running ? AppColors.blue : AppColors.red,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'الحرف',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                    Text(
                      _letter,
                      style: const TextStyle(
                        fontSize: 96,
                        fontWeight: FontWeight.w900,
                        color: AppColors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final category in _categories)
                Chip(
                  avatar: const Icon(Icons.circle, size: 10),
                  label: Text(
                    category,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const Spacer(),
          if (_running)
            BigButton(label: 'وقّفو', onPressed: _stop, color: AppColors.red)
          else
            BigButton(
              label: 'حرف جديد',
              onPressed: _newRound,
              icon: Icons.refresh_rounded,
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
