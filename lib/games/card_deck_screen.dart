import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';

final Random _random = Random();

/// لعبة كروت عامة: تعليمة + كارت + زر «كارت آخر».
/// كان `seconds` موش null، كل كارت عندو وقت.
class CardDeckScreen extends StatefulWidget {
  const CardDeckScreen({
    super.key,
    required this.title,
    required this.instruction,
    required this.items,
    this.seconds,
    this.nextLabel = 'كارت آخر',
  });

  final String title;
  final String instruction;
  final List<String> items;
  final int? seconds;
  final String nextLabel;

  @override
  State<CardDeckScreen> createState() => _CardDeckScreenState();
}

class _CardDeckScreenState extends State<CardDeckScreen> {
  late List<String> _deck;
  int _index = 0;
  int _left = 0;
  Timer? _timer;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    _deck = [...widget.items]..shuffle(_random);
    _startCard();
  }

  void _startCard() {
    _timer?.cancel();
    _expired = false;
    if (widget.seconds == null) return;
    _left = widget.seconds!;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_left <= 1) {
        timer.cancel();
        setState(() {
          _left = 0;
          _expired = true;
        });
        playHaptic(HapticFeedback.heavyImpact);
        for (var i = 0; i < 2; i++) {
          Future<void>.delayed(
            Duration(milliseconds: 200 * i),
            () => playClick(),
          );
        }
      } else {
        setState(() => _left--);
      }
    });
  }

  void _next() {
    setState(() {
      _index++;
      if (_index >= _deck.length) {
        _deck.shuffle(_random);
        _index = 0;
      }
    });
    _startCard();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _deck[_index];
    final showTimer = widget.seconds != null;
    return GamePage(
      title: widget.title,
      child: Column(
        children: [
          GameHint(widget.instruction),
          const SizedBox(height: 16),
          if (showTimer) ...[
            Row(
              children: [
                Icon(
                  Icons.timer_rounded,
                  color: _left <= 5 ? AppColors.red : AppColors.blue,
                ),
                const SizedBox(width: 8),
                Text(
                  '$_left',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: _left <= 5 ? AppColors.red : AppColors.blue,
                  ),
                ),
                const Spacer(),
                Text(
                  'كارت ${_index + 1}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _left / widget.seconds!,
                minHeight: 8,
                color: _left <= 5 ? AppColors.red : AppColors.blue,
                backgroundColor: AppColors.blue.withValues(alpha: 0.15),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: PaperCard(
                key: ValueKey<int>(_index),
                borderColor: _expired ? AppColors.red : AppColors.gold,
                child: Center(
                  child: SingleChildScrollView(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        height: 1.3,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_expired)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'وقت خلص!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.red,
                ),
              ),
            ),
          const SizedBox(height: 14),
          BigButton(label: widget.nextLabel, onPressed: _next),
        ],
      ),
    );
  }
}
