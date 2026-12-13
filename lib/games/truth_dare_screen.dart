import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/party_content.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';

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
      _isTruth = isTruth;
      _text = text;
      _last = text;
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = _isTruth ? AppColors.blue : AppColors.red;
    return GamePage(
      title:
          widget.friends ? 'حقيقة ولا تحدّي — صحاب' : 'حقيقة ولا تحدّي — عايلة',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Text(
            _isTruth ? 'حقيقة' : 'تحدّي',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 12),
          PaperCard(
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
          const Spacer(),
          BigButton(
            label: 'كارت آخر',
            onPressed: _next,
            color: color,
            icon: Icons.refresh_rounded,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _next,
            child: const Text('فوّت الكارت هذا'),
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
