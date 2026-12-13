import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quiz_content.dart';
import '../models.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';

/// سؤال اليوم: سؤال واحد كل نهار + سلسلة أيام.
class DailyQuestionScreen extends StatefulWidget {
  const DailyQuestionScreen({super.key});

  @override
  State<DailyQuestionScreen> createState() => _DailyQuestionScreenState();
}

class _DailyQuestionScreenState extends State<DailyQuestionScreen> {
  late int _dayIndex;
  late int _index;
  int _selected = -1;
  int _streak = 0;
  int _offset = 0;
  int _correctSerial = 0;
  int _wrongSerial = 0;

  @override
  void initState() {
    super.initState();
    final questions = dailyQuestions();
    final days = DateTime.now().difference(DateTime(2024, 1, 1)).inDays;
    _dayIndex = days < 0 ? 0 : days % questions.length;
    _index = _dayIndex;
  }

  List<TriviaQuestion> get _questions => dailyQuestions();

  void _answer(int option) {
    if (_selected != -1) return;
    final correct = option == _questions[_index].answer;
    setState(() {
      _selected = option;
      if (correct) {
        _correctSerial++;
      } else {
        _wrongSerial++;
      }
      if (_offset == 0) {
        _streak = correct ? _streak + 1 : 0;
      }
    });
    if (correct) {
      playHaptic(HapticFeedback.mediumImpact);
    }
  }

  void _nextQuestion() {
    setState(() {
      _offset++;
      _index = (_index + 1) % _questions.length;
      _selected = -1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final question = _questions[_index];
    return GamePage(
      title: 'سؤال اليوم',
      companionMood: _selected == -1
          ? QaadaChechiaCompanionMood.thinking
          : (_selected == question.answer
              ? QaadaChechiaCompanionMood.celebrate
              : QaadaChechiaCompanionMood.worried),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  QaadaStreakBadge(streak: _streak),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'سؤال النهار',
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              QaadaShimmer(
                active: _selected == -1,
                child: PaperCard(
                  key: ValueKey<int>(_index),
                  borderColor: AppColors.blue,
                  child: Text(
                    question.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      height: 1.35,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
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
                        _AnswerTile(
                          text: question.options[i],
                          state: _selected == -1
                              ? _AnswerState.idle
                              : i == question.answer
                                  ? _AnswerState.correct
                                  : i == _selected
                                      ? _AnswerState.wrong
                                      : _AnswerState.idle,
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
              const Spacer(),
              if (_selected != -1) ...[
                QaadaTurnBanner(
                  text: _selected == question.answer
                      ? 'صحيح! زيد نهار في السلسلة.'
                      : 'غلط. السلسلة ترجع لـ0، أما تنجّم تعاود.',
                  icon: _selected == question.answer
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: _selected == question.answer
                      ? AppColors.success
                      : AppColors.red,
                ),
                const SizedBox(height: 10),
                BigButton(
                  label: 'سؤال آخر',
                  onPressed: _nextQuestion,
                  icon: directionalForwardIcon(Directionality.of(context)),
                  iconTextDirection: TextDirection.ltr,
                ),
              ],
              const SizedBox(height: 6),
              const Text(
                'السلسلة تتخزّن في الذاكرة برك، يعني تتصفّر كي تسكّر التطبيق.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceMuted,
                ),
              ),
            ],
          ),
          if (_selected == question.answer)
            Positioned.fill(
              child: IgnorePointer(
                child: ConfettiBurst(
                  trigger: true,
                  burstId: _correctSerial,
                  particleCount: 36,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

enum _AnswerState { idle, correct, wrong }

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String text;
  final _AnswerState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _AnswerState.idle => Colors.white,
      _AnswerState.correct => AppColors.green.withValues(alpha: 0.18),
      _AnswerState.wrong => AppColors.red.withValues(alpha: 0.18),
    };
    final border = switch (state) {
      _AnswerState.idle => Colors.black12,
      _AnswerState.correct => AppColors.green,
      _AnswerState.wrong => AppColors.red,
    };
    return QaadaSelectionPop(
      selected: state != _AnswerState.idle,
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
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border, width: 2),
            ),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
