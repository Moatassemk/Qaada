import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';

final Random _random = Random();

/// تريفيا وصحّ ولا غلط: فريقين، 10 أسئلة.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.title, required this.questions});

  final String title;
  final List<TriviaQuestion> questions;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  late List<TriviaQuestion> _deck;
  int _index = 0;
  int _team = 0;
  int _selected = -1;
  bool _done = false;
  final List<int> _scores = [0, 0];
  int _correctSerial = 0;
  int _wrongSerial = 0;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    _buildDeck();
  }

  void _buildDeck() {
    _deck = [...widget.questions]..shuffle(_random);
    if (_deck.length > 10) _deck = _deck.sublist(0, 10);
    _index = 0;
    _team = 0;
    _selected = -1;
    _done = false;
    _streak = 0;
    _scores[0] = 0;
    _scores[1] = 0;
  }

  void _answer(int option) {
    if (_selected != -1) return;
    setState(() {
      _selected = option;
      if (option == _deck[_index].answer) {
        _scores[_team]++;
        _correctSerial++;
        _streak++;
      } else {
        _wrongSerial++;
        _streak = 0;
      }
    });
    playHaptic(HapticFeedback.lightImpact);
  }

  void _next() {
    if (_index + 1 >= _deck.length) {
      setState(() => _done = true);
    } else {
      setState(() {
        _index++;
        _team = 1 - _team;
        _selected = -1;
      });
    }
  }

  void _restart() {
    setState(_buildDeck);
  }

  @override
  Widget build(BuildContext context) {
    if (_done) {
      final winner =
          _scores[0] == _scores[1] ? null : (_scores[0] > _scores[1] ? 0 : 1);
      return GamePage(
        title: widget.title,
        companionMood: QaadaChechiaCompanionMood.celebrate,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const QaadaChechiaCompanion(
                  size: 112,
                  mood: QaadaChechiaCompanionMood.celebrate,
                  phrases: ['مبروك!', 'قعدة قوية!'],
                  showPhrase: true,
                ),
                const QaadaPulse(
                  maxScale: 1.1,
                  child: Icon(Icons.emoji_events_rounded,
                      size: 56, color: AppColors.gold),
                ),
                const SizedBox(height: 16),
                Text(
                  winner == null ? 'تعادلو!' : 'الفريق ${winner + 1} ربح',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    QaadaCountUp(
                      value: _scores[0],
                      fromZero: true,
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: AppColors.blue,
                      ),
                    ),
                    const Text(
                      ' — ',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: AppColors.blue,
                      ),
                    ),
                    QaadaCountUp(
                      value: _scores[1],
                      fromZero: true,
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        color: AppColors.blue,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                BigButton(
                  label: 'العب مرّة أخرى',
                  onPressed: _restart,
                  icon: Icons.refresh_rounded,
                ),
              ],
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: ConfettiBurst(trigger: true, particleCount: 42),
              ),
            ),
          ],
        ),
      );
    }

    final question = _deck[_index];
    return GamePage(
      title: widget.title,
      companionMood: _selected == -1
          ? QaadaChechiaCompanionMood.thinking
          : (_selected == question.answer
              ? QaadaChechiaCompanionMood.cheer
              : QaadaChechiaCompanionMood.worried),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < 2; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: qaadaReduceMotion(context)
                        ? Duration.zero
                        : AppMotion.phase,
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: i == _team
                          ? AppColors.teams[i]
                          : AppColors.teams[i].withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'الفريق ${i + 1}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: i == _team
                                ? onColor(AppColors.teams[i])
                                : AppColors.ink,
                          ),
                        ),
                        QaadaCountUp(
                          value: _scores[i],
                          semanticLabel: 'نقاط الفريق ${i + 1} ${_scores[i]}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: i == _team
                                ? onColor(AppColors.teams[i])
                                : AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'سؤال ${_index + 1} من ${_deck.length}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: 8),
          QaadaAnimatedProgress(
            value: (_index + 1) / _deck.length,
            color: AppColors.teams[_team],
          ),
          if (_streak >= 2) ...[
            const SizedBox(height: 8),
            Center(
                child: QaadaStreakBadge(
                    streak: _streak, label: 'صحيح على التوالي')),
          ],
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: [
                QaadaPhaseSwitcher(
                  duration: AppMotion.phase,
                  slide: const Offset(0, 16),
                  child: PaperCard(
                    key: ValueKey<int>(_index),
                    borderColor: AppColors.teams[_team],
                    child: Column(
                      children: [
                        Text(
                          'دور الفريق ${_team + 1}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.teams[_team],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          question.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            height: 1.35,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < question.options.length; i++) ...[
                  QaadaEntrance(
                    index: i,
                    offset: const Offset(0, 12),
                    child: QaadaShake(
                      trigger: _selected == i && i != question.answer
                          ? _wrongSerial
                          : 0,
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          _OptionTile(
                            text: question.options[i],
                            state: _selected == -1
                                ? _OptionState.idle
                                : i == question.answer
                                    ? _OptionState.correct
                                    : i == _selected
                                        ? _OptionState.wrong
                                        : _OptionState.idle,
                            onTap: _selected == -1 ? () => _answer(i) : null,
                          ),
                          if (_selected == i && i == question.answer)
                            Positioned(
                              top: -28,
                              child: QaadaSparkleBurst(
                                trigger: _correctSerial,
                                color: AppColors.success,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (_selected != -1)
            BigButton(
              label: _index + 1 >= _deck.length
                  ? 'شوف النتيجة'
                  : 'السؤال اللي بعدو',
              onPressed: _next,
              icon: directionalForwardIcon(Directionality.of(context)),
              iconTextDirection: TextDirection.ltr,
            ),
        ],
      ),
    );
  }
}

enum _OptionState { idle, correct, wrong }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String text;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _OptionState.idle => Colors.white,
      _OptionState.correct => AppColors.green.withValues(alpha: 0.18),
      _OptionState.wrong => AppColors.red.withValues(alpha: 0.18),
    };
    final border = switch (state) {
      _OptionState.idle => Colors.black12,
      _OptionState.correct => AppColors.green,
      _OptionState.wrong => AppColors.red,
    };
    return QaadaSelectionPop(
      selected: state != _OptionState.idle,
      enabled: onTap != null,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration:
                qaadaReduceMotion(context) ? Duration.zero : AppMotion.phase,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                if (state == _OptionState.correct)
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.green),
                if (state == _OptionState.wrong)
                  const Icon(Icons.cancel_rounded, color: AppColors.red),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
