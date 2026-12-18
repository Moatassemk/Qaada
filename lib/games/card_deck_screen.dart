import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/game_stats.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/fun_motion.dart';
import '../reporting/card_report.dart';
import '../widgets/report_card_button.dart';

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
    this.judgesVote = false,
  });

  final String title;
  final String instruction;
  final List<String> items;
  final int? seconds;
  final String nextLabel;
  final bool judgesVote;

  @override
  State<CardDeckScreen> createState() => _CardDeckScreenState();
}

class _CardDeckScreenState extends State<CardDeckScreen> {
  late List<String> _deck;
  int _index = 0;
  int _left = 0;
  Timer? _timer;
  bool _expired = false;
  int _dealSerial = 0;
  int _survivalStreak = 0;
  bool _judged = false;

  @override
  void initState() {
    super.initState();
    _deck = [...widget.items]..shuffle(_random);
    _startCard();
  }

  void _pauseTimer() => _timer?.cancel();

  void _resumeTimer() {
    if (widget.seconds == null || _expired || _left <= 0) return;
    _timer?.cancel();
    _startTicking();
  }

  void _startCard() {
    _timer?.cancel();
    _expired = false;
    if (widget.seconds == null) return;
    _left = widget.seconds!;
    _startTicking();
  }

  void _startTicking() {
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

  void _judge(bool laughed) {
    setState(() {
      _judged = true;
      _survivalStreak = laughed ? 0 : _survivalStreak + 1;
    });
    playHaptic(HapticFeedback.mediumImpact);
    if (widget.judgesVote) {
      unawaited(
        GameStats.recordResult(
          widget.title,
          _survivalStreak,
          won: !laughed && _survivalStreak >= 5,
        ),
      );
    }
  }

  void _next() {
    playHaptic(HapticFeedback.selectionClick);
    setState(() {
      _dealSerial++;
      _judged = false;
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
      actions: [
        ReportCardButton(
          target: CardReportTarget.public(
            gameId: 'card_deck',
            gameTitle: widget.title,
            cardText: text,
            context: widget.instruction,
          ),
          onSheetOpen: _pauseTimer,
          onSheetClose: _resumeTimer,
        ),
      ],
      companionMood: _expired
          ? QaadaChechiaCompanionMood.worried
          : (_left <= 5 && showTimer
              ? QaadaChechiaCompanionMood.thinking
              : QaadaChechiaCompanionMood.idle),
      child: Column(
        children: [
          GameHint(widget.instruction),
          const SizedBox(height: 16),
          if (showTimer) ...[
            Row(
              children: [
                QaadaPulse(
                  active: _left <= 5,
                  maxScale: 1.14,
                  child: Icon(
                    Icons.timer_rounded,
                    color: _left <= 5 ? AppColors.red : AppColors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                QaadaPhaseSwitcher(
                  duration: AppMotion.fast,
                  slide: const Offset(0, 6),
                  child: Text(
                    '$_left',
                    key: ValueKey<int>(_left),
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: _left <= 5 ? AppColors.red : AppColors.blue,
                    ),
                  ),
                ),
                const Spacer(),
                QaadaTurnBanner(
                  text: 'كارت ${_index + 1}',
                  icon: Icons.style_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
            const SizedBox(height: 8),
            QaadaAnimatedProgress(
              value: _left / widget.seconds!,
              minHeight: 8,
              urgent: _left <= 5,
              color: _left <= 5 ? AppColors.red : AppColors.blue,
              backgroundColor: AppColors.blue.withValues(alpha: 0.15),
            ),
            const SizedBox(height: 16),
          ],
          Expanded(
            child: QaadaShake(
              trigger: _expired ? _dealSerial + 1 : 0,
              child: QaadaPhaseSwitcher(
                duration: AppMotion.cardSwap,
                slide: const Offset(0, 24),
                child: QaadaEntrance(
                  key: ValueKey<int>(_dealSerial),
                  offset: const Offset(0, 26),
                  beginRotation: _dealSerial.isEven ? -0.018 : 0.018,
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
            ),
          ),
          if (_expired)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: QaadaTurnBanner(
                text: 'وفى الوقت!',
                icon: Icons.timer_off_rounded,
                color: AppColors.red,
              ),
            ),
          if (widget.judgesVote) ...[
            const SizedBox(height: 10),
            QaadaTurnBanner(
              text: _survivalStreak >= 4
                  ? 'الجولة الأخيرة! كان ما تضحكش تربح'
                  : 'الجماعة تقرّر · سلسلة النجاة $_survivalStreak',
              icon: Icons.how_to_vote_rounded,
              color: AppColors.danger,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: BigButton(
                    label: 'ضحك!',
                    color: AppColors.red,
                    onPressed: _judged ? null : () => _judge(true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BigButton(
                    label: 'ما ضحكش',
                    color: AppColors.green,
                    onPressed: _judged ? null : () => _judge(false),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          BigButton(label: widget.nextLabel, onPressed: _next),
        ],
      ),
    );
  }
}
