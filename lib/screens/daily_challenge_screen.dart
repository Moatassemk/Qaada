import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../data/daily_challenge.dart';
import '../data/game_results.dart';
import '../games/game_ui.dart';
import '../models.dart';
import '../theme.dart';
import '../utils/result_share.dart';
import '../widgets/fun_motion.dart';

/// تحدي يومي: 7 أسئلة تريفيا بنفس الترتيب للجميع، مع مشاركة النتيجة.
class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({super.key});

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  late final List<TriviaQuestion> _questions = DailyChallenge.todayQuestions();
  int _index = 0;
  int _score = 0;
  int? _selected;
  bool _done = false;
  int? _bestToday;

  @override
  void initState() {
    super.initState();
    _loadBest();
  }

  Future<void> _loadBest() async {
    try {
      final best = await DailyChallenge.bestForToday();
      if (mounted && best != null) setState(() => _bestToday = best);
    } on Object {
      // بلا رقم؛ النتيجة الجديدة تتعرض برك.
    }
  }

  void _choose(int option) {
    if (_selected != null) return;
    final correct = _questions[_index].answer == option;
    setState(() {
      _selected = option;
      if (correct) _score++;
    });
    if (correct) {
      HapticFeedback.lightImpact().catchError((Object _) {});
    }
  }

  Future<void> _next() async {
    if (_selected == null) return;
    if (_index + 1 < _questions.length) {
      setState(() {
        _index++;
        _selected = null;
      });
      return;
    }
    setState(() {
      _done = true;
    });
    await DailyChallenge.saveScore(_score);
    await recordGameResult(
      game: 'تحدي اليوم',
      teams: const ['إنت'],
      scores: [_score],
      score: _score,
      won: _score >= (_questions.length / 2).ceil(),
      detail: '$_score من ${_questions.length}',
    );
    final best = await DailyChallenge.bestForToday();
    if (mounted) setState(() => _bestToday = best ?? _score);
  }

  Future<void> _share() async {
    await shareResultImage(
      context: context,
      game: 'تحدي اليوم',
      teams: const ['إنت'],
      scores: [_score],
      extra: '$_score من ${_questions.length} في ${DailyChallenge.todayKey}',
    );
  }

  Future<void> _shareTextOnly() async {
    final text = resultShareText(
      game: 'تحدي اليوم',
      teams: const ['إنت'],
      scores: [_score],
      extra: '$_score من ${_questions.length} في ${DailyChallenge.todayKey}',
    );
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, subject: 'تحدي قعدة اليوم'),
      );
    } on Object {
      await Clipboard.setData(ClipboardData(text: text));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GamePage(
      title: 'تحدي اليوم',
      companionMood: _done
          ? QaadaChechiaCompanionMood.celebrate
          : QaadaChechiaCompanionMood.thinking,
      companionPhrase: 'نفس الأسئلة للجميع!',
      child: _done ? _buildResult(context) : _buildQuestion(context),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final question = _questions[_index];
    final selected = _selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'السؤال ${_index + 1} من ${_questions.length}',
              style: AppType.label.copyWith(
                color: AppColors.onSurfaceMuted,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(
              '$_score نقطة',
              style: AppType.label.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (_index + 1) / _questions.length,
            minHeight: 8,
            backgroundColor: AppColors.surfaceSunken,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 18),
        PaperCard(
          variant: PaperCardVariant.elevated,
          child: Text(
            question.text,
            textAlign: TextAlign.center,
            style: AppType.title.copyWith(
              color: AppColors.primaryDeep,
              fontSize: 22,
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < question.options.length; i++) ...[
          _OptionButton(
            text: question.options[i],
            color: selected == null
                ? AppColors.primary
                : i == question.answer
                    ? AppColors.success
                    : i == selected
                        ? AppColors.danger
                        : AppColors.outlineStrong,
            selected: selected == i,
            correct: selected != null && i == question.answer,
            onTap: selected == null ? () => _choose(i) : null,
          ),
          const SizedBox(height: 8),
        ],
        const Spacer(),
        if (selected != null)
          BigButton(
            label: _index + 1 < _questions.length
                ? 'السؤال التالي'
                : 'شوف النتيجة',
            icon: directionalForwardIcon(Directionality.of(context)),
            iconTextDirection: TextDirection.ltr,
            iconPosition: IconPosition.end,
            onPressed: _next,
          ),
      ],
    );
  }

  Widget _buildResult(BuildContext context) {
    final total = _questions.length;
    final percent = _score / total;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          const Center(
            child: QaadaChechiaCompanion(
              size: 110,
              mood: QaadaChechiaCompanionMood.celebrate,
              phrases: ['برافو!', 'تحدي قوي!'],
              showPhrase: true,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            percent >= 0.8
                ? 'أسطورة!'
                : percent >= 0.5
                    ? 'عمل مليح!'
                    : 'عاود جرّب غدوة',
            textAlign: TextAlign.center,
            style: AppType.headline.copyWith(
              color: AppColors.primaryDeep,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$_score من $total',
            textAlign: TextAlign.center,
            style: AppType.countdown.copyWith(
              color: AppColors.primary,
              fontSize: 48,
              height: 1.1,
            ),
          ),
          if (_bestToday != null) ...[
            const SizedBox(height: 4),
            Text(
              'أفضل نتيجة اليوم: $_bestToday',
              textAlign: TextAlign.center,
              style: AppType.label.copyWith(
                color: AppColors.onSurfaceMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 18),
          PaperCard(
            variant: PaperCardVariant.standard,
            child: Column(
              children: [
                for (var i = 0; i < total; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.quiz_rounded,
                          size: 16,
                          color: AppColors.onSurfaceMuted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _questions[i].text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.bodySmall.copyWith(
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BigButton(
            label: 'شارك النتيجة',
            icon: Icons.share_rounded,
            onPressed: _share,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _shareTextOnly,
            icon: const Icon(Icons.chat_rounded, size: 18),
            label: const Text('شارك النص برك'),
          ),
          const SizedBox(height: 8),
          BigButton(
            label: 'ارجع للرئيسية',
            variant: BigButtonVariant.ghost,
            icon: Icons.home_rounded,
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          ),
        ],
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.text,
    required this.color,
    required this.selected,
    required this.correct,
    required this.onTap,
  });

  final String text;
  final Color color;
  final bool selected;
  final bool correct;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final active = selected || correct;
    return Material(
      color: active ? color.withValues(alpha: 0.12) : AppColors.surfaceRaised,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? color : AppColors.outline,
              width: active ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: AppType.bodyStrong.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              if (correct)
                Icon(Icons.check_circle_rounded, color: color, size: 20)
              else if (selected)
                Icon(Icons.cancel_rounded, color: color, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
