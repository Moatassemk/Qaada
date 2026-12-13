import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/quiz_content.dart';
import '../models.dart';
import '../theme.dart';
import 'game_ui.dart';
import '../utils/feedback.dart';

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.gold, width: 1.5),
                ),
                child: Text(
                  '🔥 $_streak أيام',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.deepBlue,
                  ),
                ),
              ),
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
          PaperCard(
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
          const SizedBox(height: 16),
          for (var i = 0; i < question.options.length; i++) ...[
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
            const SizedBox(height: 10),
          ],
          const Spacer(),
          if (_selected != -1) ...[
            Text(
              _selected == question.answer
                  ? 'صحيح! زيد يوم في السلسلة.'
                  : 'غلط. السلسلة ترجع لـ0، بصح تنجّم تعاود.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _selected == question.answer
                    ? AppColors.green
                    : AppColors.red,
              ),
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
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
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
    );
  }
}
