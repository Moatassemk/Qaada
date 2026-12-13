import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/fun_motion.dart';

final Random _random = Random();

/// حقيقة ولا تحدّي: نسخة عايلة أو نسخة صحاب.
class TruthDareScreen extends StatefulWidget {
  const TruthDareScreen({super.key, required this.friends});

  final bool friends;

  @override
  State<TruthDareScreen> createState() => _TruthDareScreenState();
}

class _TruthDareScreenState extends State<TruthDareScreen> {
  bool _isTruth = true;
  String _text = '';
  String? _last;
  int _serial = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final truths = widget.friends ? truthFriends : truthFamily;
    final dares = widget.friends ? dareFriends : dareFamily;
    final isTruth = _random.nextBool();
    final pool = isTruth ? truths : dares;
    var text = pool[_random.nextInt(pool.length)];
    var guard = 0;
    while (text == _last && guard++ < 10) {
      text = pool[_random.nextInt(pool.length)];
    }
    playHaptic(HapticFeedback.selectionClick);
    setState(() {
      _serial++;
      _isTruth = isTruth;
      _text = text;
      _last = text;
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = _isTruth ? AppColors.blue : AppColors.red;
    return GamePage(
      companionMood: _isTruth
          ? QaadaChechiaCompanionMood.thinking
          : QaadaChechiaCompanionMood.cheer,
      title:
          widget.friends ? 'حقيقة ولا تحدّي — صحاب' : 'حقيقة ولا تحدّي — عايلة',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          QaadaPhaseSwitcher(
            duration: AppMotion.phase,
            slide: const Offset(0, -12),
            child: Text(
              _isTruth ? 'حقيقة' : 'تحدّي',
              key: ValueKey<bool>(_isTruth),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              QaadaPhaseSwitcher(
                duration: AppMotion.cardSwap,
                slide: const Offset(0, 22),
                child: PaperCard(
                  key: ValueKey<int>(_serial),
                  borderColor: color,
                  child: SizedBox(
                    height: 260,
                    child: Center(
                      child: SingleChildScrollView(
                        child: Text(
                          _text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            height: 1.4,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -30,
                child: QaadaSparkleBurst(trigger: _serial, color: color),
              ),
            ],
          ),
          const Spacer(),
          BigButton(
            label: 'كارت آخر',
            onPressed: _next,
            color: color,
            icon: Icons.refresh_rounded,
          ),
          const SizedBox(height: 8),
          QaadaPressable(
            haptic: true,
            child: TextButton(
              onPressed: _next,
              child: const Text('فوّت الكارت هذا'),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'الكارت يتغيّر بين حقيقة وتحدّي بشكل عشوائي.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }
}
