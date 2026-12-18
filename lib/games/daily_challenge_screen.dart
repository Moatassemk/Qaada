import '../flutter_material.dart';

import '../data/daily_challenge.dart';
import '../data/game_results.dart';
import '../data/game_rules.dart';
import '../models.dart';
import '../theme.dart';
import '../utils/result_share.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';
import 'game_ui.dart';

/// تحدي يومي: 5 أسئلة نفسها للجميع كل نهار، محاولة وحدة، ونتيجة قابلة للمشاركة.
class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({super.key, this.now});

  /// للاختبارات: تاريخ ثابت بدل تاريخ الجهاز.
  final DateTime? now;

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  late final DateTime _date = widget.now ?? DateTime.now();
  late final String _dateKey = GameResults.dateKey(_date);
  late final List<TriviaQuestion> _questions =
      dailyChallengeQuestions(_date, count: dailyChallengeQuestionCount);

  bool _loaded = false;
  bool _finished = false;
  int _index = 0;
  int _score = 0;
  int? _selected;
  final List<bool> _answers = [];

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final results = GameResults.instance;
    await results.load();
    if (!mounted) return;
    final saved = results.dailyScoreForDateKey(_dateKey);
    setState(() {
      _loaded = true;
      if (saved >= 0) {
        _finished = true;
        _score = saved;
        _answers
          ..clear()
          ..addAll(List<bool>.filled(_questions.length, false));
      }
    });
  }

  void _answer(int option) {
    if (_selected != null || _finished) return;
    final correct = option == _questions[_index].answer;
    setState(() {
      _selected = option;
      _answers.add(correct);
      if (correct) _score++;
    });
  }

  Future<void> _next() async {
    if (_selected == null) return;
    if (_index + 1 >= _questions.length) {
      await _finish();
      return;
    }
    setState(() {
      _index++;
      _selected = null;
    });
  }

  Future<void> _finish() async {
    if (_finished) return;
    setState(() => _finished = true);
    final unlocked = await GameResults.instance.recordDaily(
      dateKey: _dateKey,
      score: _score,
      total: _questions.length,
      playedAt: _date,
    );
    if (!mounted) return;
    if (unlocked.isNotEmpty) {
      final titles = [
        for (final id in unlocked)
          for (final achievement in achievementDefinitions)
            if (achievement.id == id) achievement.title,
      ];
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('إنجاز جديد: ${titles.join('، ')}')),
      );
    }
  }

  Future<void> _share() async {
    await shareResultWithFeedback(
      context,
      ResultShareData(
        gameTitle: dailyChallengeGameTitle,
        headline: 'نتيجة تحدي اليوم',
        detail: '$_score/${_questions.length}',
        playedAt: _date,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rule = gameRuleFor(id: dailyChallengeGameId);
    return GamePage(
      title: rule.title,
      gameId: dailyChallengeGameId,
      companionMood: _finished
          ? (_score >= 4
              ? QaadaChechiaCompanionMood.celebrate
              : QaadaChechiaCompanionMood.cheer)
          : QaadaChechiaCompanionMood.thinking,
      child: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _finished
              ? _DailyResultView(
                  dateKey: _dateKey,
                  score: _score,
                  total: _questions.length,
                  answers: _answers,
                  streak: GameResults.instance.dailyStreak(now: _date),
                  onShare: _share,
                )
              : _buildQuestion(context),
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final question = _questions[_index];
    final isLast = _index + 1 >= _questions.length;
    final selected = _selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'السؤال ${_index + 1} من ${_questions.length}',
                style: AppType.label.copyWith(
                  color: AppColors.onSurfaceMuted,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              'نقاط: $_score',
              style: AppType.label.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        QaadaAnimatedProgress(
          value: (_index + (selected == null ? 0 : 1)) / _questions.length,
          color: AppColors.accentGold,
        ),
        const SizedBox(height: AppSpace.md),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PaperCard(
                  key: ValueKey<int>(_index),
                  animateEntrance: false,
                  borderColor: AppColors.blue,
                  child: Text(
                    question.text,
                    textAlign: TextAlign.center,
                    style: AppType.sectionTitle.copyWith(
                      color: AppColors.ink,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                for (var i = 0; i < question.options.length; i++) ...[
                  _DailyOption(
                    text: question.options[i],
                    state: selected == null
                        ? _DailyOptionState.idle
                        : i == question.answer
                            ? _DailyOptionState.correct
                            : i == selected
                                ? _DailyOptionState.wrong
                                : _DailyOptionState.idle,
                    onTap: selected == null ? () => _answer(i) : null,
                  ),
                  const SizedBox(height: AppSpace.sm),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.sm),
        if (selected != null) ...[
          QaadaTurnBanner(
            text: selected == question.answer
                ? 'صحيح! زيد نقطة.'
                : 'غلط. الجواب الصحيح: ${question.options[question.answer]}',
            icon: selected == question.answer
                ? Icons.check_circle_rounded
                : Icons.cancel_rounded,
            color: selected == question.answer
                ? AppColors.success
                : AppColors.danger,
          ),
          const SizedBox(height: AppSpace.sm),
        ],
        BigButton(
          label: isLast ? 'شوف النتيجة' : 'السؤال اللي بعدو',
          onPressed: selected == null ? null : _next,
          icon: directionalForwardIcon(Directionality.of(context)),
          iconTextDirection: TextDirection.ltr,
          iconPosition: IconPosition.end,
        ),
      ],
    );
  }
}

enum _DailyOptionState { idle, correct, wrong }

class _DailyOption extends StatelessWidget {
  const _DailyOption({
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String text;
  final _DailyOptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _DailyOptionState.idle => AppColors.surfaceRaised,
      _DailyOptionState.correct => AppColors.green.withValues(alpha: 0.18),
      _DailyOptionState.wrong => AppColors.red.withValues(alpha: 0.18),
    };
    final border = switch (state) {
      _DailyOptionState.idle => AppColors.outline,
      _DailyOptionState.correct => AppColors.green,
      _DailyOptionState.wrong => AppColors.red,
    };
    return QaadaSelectionPop(
      selected: state != _DailyOptionState.idle,
      enabled: onTap != null,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: border, width: 2),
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
                if (state == _DailyOptionState.correct)
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.success),
                if (state == _DailyOptionState.wrong)
                  const Icon(Icons.cancel_rounded, color: AppColors.danger),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyResultView extends StatelessWidget {
  const _DailyResultView({
    required this.dateKey,
    required this.score,
    required this.total,
    required this.answers,
    required this.streak,
    required this.onShare,
  });

  final String dateKey;
  final int score;
  final int total;
  final List<bool> answers;
  final int streak;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpace.sm),
              const Center(
                child: QaadaChechiaCompanion(
                  size: 112,
                  mood: QaadaChechiaCompanionMood.celebrate,
                  phrases: ['برافو!', 'نتيجة باهية!', 'شاركها مع صحابك!'],
                  showPhrase: true,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                'نتيجة تحدي اليوم',
                textAlign: TextAlign.center,
                style: AppType.sectionTitle.copyWith(
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              QaadaCountUp(
                value: score,
                fromZero: true,
                style: AppType.score.copyWith(
                  color: score >= 4 ? AppColors.success : AppColors.primary,
                ),
              ),
              Text(
                'من $total',
                textAlign: TextAlign.center,
                style: AppType.body.copyWith(color: AppColors.onSurfaceMuted),
              ),
              const SizedBox(height: AppSpace.md),
              PaperCard(
                animateEntrance: false,
                padding: const EdgeInsets.all(AppSpace.md),
                child: Column(
                  children: [
                    Text(
                      'تحدّي $dateKey',
                      textDirection: TextDirection.ltr,
                      style: AppType.label.copyWith(
                        color: AppColors.onSurfaceMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpace.sm),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpace.xs,
                      runSpacing: AppSpace.xs,
                      children: [
                        for (var i = 0; i < total; i++)
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: (i < answers.length && answers[i])
                                  ? AppColors.success.withValues(alpha: 0.16)
                                  : AppColors.surfaceSunken,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: (i < answers.length && answers[i])
                                    ? AppColors.success
                                    : AppColors.outline,
                              ),
                            ),
                            child: Icon(
                              (i < answers.length && answers[i])
                                  ? Icons.check_rounded
                                  : Icons.close_rounded,
                              color: (i < answers.length && answers[i])
                                  ? AppColors.success
                                  : AppColors.onSurfaceMuted,
                            ),
                          ),
                      ],
                    ),
                    if (streak > 0) ...[
                      const SizedBox(height: AppSpace.md),
                      QaadaStreakBadge(
                        streak: streak,
                        label: 'أيام ورا بعضهم',
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                'التحدي الجاي يتفتح غدوة بأسئلة جديدة. تنجّم تشارك نتيجتك توّا:',
                textAlign: TextAlign.center,
                style: AppType.bodySmall.copyWith(
                  color: AppColors.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              BigButton(
                label: 'شارك النتيجة مع صحابك',
                variant: BigButtonVariant.gold,
                icon: Icons.share_rounded,
                onPressed: onShare,
              ),
            ],
          ),
        ),
        if (score == total)
          const Positioned.fill(
            child: IgnorePointer(
              child: ConfettiBurst(trigger: true, particleCount: 40),
            ),
          ),
      ],
    );
  }
}
