import 'package:flutter/material.dart';

import '../data/cards.dart';
import '../data/party_content.dart';
import '../games/card_deck_screen.dart';
import '../games/five_things_screen.dart';
import '../games/game_ui.dart';
import '../games/impostor_screen.dart';
import '../games/most_likely_screen.dart';
import '../games/word_bomb_screen.dart';
import '../models.dart';
import '../screens/setup_screen.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/confetti_burst.dart';
import '../widgets/fun_motion.dart';
import 'quick_party_plan.dart';
import 'quick_party_prefs.dart';

/// عرض محطة: عنوان، شرح قصير، أيقونة ولون — نفس هوية الهب.
class _StationLook {
  const _StationLook(this.title, this.how, this.icon, this.color);

  final String title;
  final String how;
  final IconData icon;
  final Color color;
}

const Map<QuickPartyGame, _StationLook> _looks = {
  QuickPartyGame.mostLikely: _StationLook(
    'شكون الأكثر احتمالاً؟',
    'صوّتو على صاحبكم اللي ينطبق عليه السؤال أكثر.',
    Icons.how_to_vote_rounded,
    AppColors.danger,
  ),
  QuickPartyGame.fiveThings: _StationLook(
    'خمسة حوايج',
    'سمّي خمسة في الوقت اللي عندك، قبل ما يوفى.',
    Icons.filter_5_rounded,
    AppColors.danger,
  ),
  QuickPartyGame.taboo: _StationLook(
    'ما تقولهاش',
    'اشرح الكلمة لفريقك من غير الكلمات الممنوعة.',
    Icons.record_voice_over_rounded,
    AppColors.primary,
  ),
  QuickPartyGame.charades: _StationLook(
    'مثّل',
    'مثّل الموقف من غير ما تحكي حتى كلمة، والباقي يخمّن.',
    Icons.theater_comedy_rounded,
    AppColors.goldDeep,
  ),
  QuickPartyGame.impostor: _StationLook(
    'شكون ما يعرفش؟',
    'واحد ما يعرفش الكلمة، والجماعة تكشفو بالأسئلة والتصويت.',
    Icons.visibility_off_rounded,
    AppColors.danger,
  ),
  QuickPartyGame.wordBomb: _StationLook(
    'بومبة الكلمة',
    'قول كلمة فيها المقطع قبل ما تنفجر البومبة.',
    Icons.timer_rounded,
    AppColors.danger,
  ),
  QuickPartyGame.dontLaugh: _StationLook(
    'ما تضحكش',
    'نفّذ الكارت وحافظ على وجهك جدّي حتى يخلص الوقت.',
    Icons.sentiment_neutral_rounded,
    AppColors.danger,
  ),
};

/// الشاشة الأصلية لكل لعبة، بنفس إعدادات الهب بالضبط.
Widget buildQuickPartyStation(QuickPartyStation station) =>
    switch (station.game) {
      QuickPartyGame.mostLikely => const MostLikelyScreen(),
      QuickPartyGame.fiveThings => const FiveThingsScreen(),
      QuickPartyGame.taboo => SetupScreen(
          initialPackIds: [basicPack.id],
          initialMode: ChallengeMode.taboo,
          title: 'ما تقولهاش',
        ),
      QuickPartyGame.charades => SetupScreen(
          initialPackIds: [basicPack.id],
          initialMode: ChallengeMode.charades,
          title: 'مثّل',
        ),
      QuickPartyGame.impostor => const ImpostorScreen(),
      QuickPartyGame.wordBomb => const WordBombScreen(),
      QuickPartyGame.dontLaugh => CardDeckScreen(
          title: 'ما تضحكش',
          instruction: 'نفّذ الكارت وحاول ما تضحكش حتى يخلص الوقت.',
          items: laughLines,
          seconds: 30,
          judgesVote: true,
        ),
    };

enum _Stage { setup, station, summary }

/// «قعدة سريعة»: اختار الوقت وعدد اللاعبين، والتطبيق يركّبلك
/// تسلسل محطات من ألعاب القعدة، محطة بعد محطة، حتى الختام.
class QuickPartyScreen extends StatefulWidget {
  const QuickPartyScreen({super.key, this.stationBuilder, this.initialPrefs});

  /// للاختبارات: بديل خفيف لشاشات الألعاب الحقيقية.
  final Widget Function(QuickPartyStation station)? stationBuilder;

  /// للاختبارات: اختيار بداية بدل قراءته من التفضيلات.
  final QuickPartyPrefs? initialPrefs;

  @override
  State<QuickPartyScreen> createState() => _QuickPartyScreenState();
}

class _QuickPartyScreenState extends State<QuickPartyScreen> {
  _Stage _stage = _Stage.setup;
  int _minutes = QuickPartyPrefs.defaults.minutes;
  int _players = QuickPartyPrefs.defaults.players;
  bool _touchedChoice = false;

  QuickPartyPlan? _plan;
  int _index = 0;

  /// نتيجة كل محطة: true تلعبت، false تفوّتت، null ما وصلنالهاش.
  List<bool?> _results = const [];
  final Stopwatch _clock = Stopwatch();
  bool _finishedEarly = false;

  QuickPartyPlan get _preview =>
      buildQuickPartyPlan(players: _players, minutes: _minutes);

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPrefs;
    if (initial != null) {
      _minutes = initial.minutes;
      _players = initial.players;
    } else {
      QuickPartyPrefs.load().then((prefs) {
        if (!mounted || _touchedChoice) return;
        setState(() {
          _minutes = prefs.minutes;
          _players = prefs.players;
        });
      });
    }
  }

  void _choose({int? minutes, int? players}) {
    setState(() {
      _touchedChoice = true;
      if (minutes != null) _minutes = minutes;
      if (players != null) _players = players;
    });
  }

  void _start() {
    final plan = _preview;
    QuickPartyPrefs.save(minutes: plan.minutes, players: plan.players);
    setState(() {
      _plan = plan;
      _index = 0;
      _results = List<bool?>.filled(plan.stations.length, null);
      _finishedEarly = false;
      _stage = _Stage.station;
    });
    _clock
      ..reset()
      ..start();
  }

  Future<void> _playStation() async {
    final plan = _plan!;
    final station = plan.stations[_index];
    final builder = widget.stationBuilder ?? buildQuickPartyStation;
    await Navigator.of(context)
        .push(QaadaPageRoute<void>(builder: (_) => builder(station)));
    if (!mounted) return;
    _completeStation(played: true);
  }

  void _skipStation() => _completeStation(played: false);

  void _completeStation({required bool played}) {
    final plan = _plan!;
    setState(() {
      _results[_index] = played;
      if (_index + 1 >= plan.stations.length) {
        _clock.stop();
        _stage = _Stage.summary;
      } else {
        _index++;
      }
    });
  }

  Future<void> _confirmExit() async {
    final playedAny = _results.any((result) => result == true);
    final exit = await showQaadaDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تخرج من القعدة؟'),
        content: Text(
          playedAny
              ? 'المحطات اللي لعبتها تتسجّل، وتشوف ملخّص القعدة.'
              : 'القعدة ما بداتش بالحق، ترجع للرئيسية.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('كمّل القعدة'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('اخرج'),
          ),
        ],
      ),
    );
    if (exit != true || !mounted) return;
    if (playedAny) {
      _clock.stop();
      setState(() {
        _finishedEarly = true;
        _stage = _Stage.summary;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  void _restart() {
    setState(() {
      _stage = _Stage.setup;
      _plan = null;
      _results = const [];
      _index = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            QaadaChechiaCompanion(
              size: 38,
              mood: _stage == _Stage.summary
                  ? QaadaChechiaCompanionMood.celebrate
                  : QaadaChechiaCompanionMood.cheer,
              phrases: const ['قعدة سريعة!', 'يلا نبداو؟', 'محطة بعد محطة!'],
            ),
            const SizedBox(width: AppSpace.xs),
            const Flexible(
              child: Text(
                'قعدة سريعة',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (_stage == _Stage.station)
            IconButton(
              tooltip: 'اخرج من القعدة',
              onPressed: _confirmExit,
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: QaadaPhaseSwitcher(
            alignment: Alignment.topCenter,
            child: SizedBox.expand(
              key: ValueKey('quick-party-$_stage-$_index'),
              child: switch (_stage) {
                _Stage.setup => _buildSetup(context),
                _Stage.station => _buildStation(context),
                _Stage.summary => _buildSummary(context),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSetup(BuildContext context) {
    final plan = _preview;
    return SingleChildScrollView(
      key: const ValueKey('quick-party-setup'),
      padding: AppSpace.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: AppGradients.night,
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppElevation.level2,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  PositionedDirectional(
                    end: -20,
                    top: -30,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 120,
                      color: AppColors.jasmine.withValues(alpha: 0.08),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      14,
                      12,
                      14,
                      12,
                    ),
                    child: Row(
                      children: [
                        const QaadaChechiaCompanion(
                          size: 64,
                          mood: QaadaChechiaCompanionMood.cheer,
                          phrase: 'ضغطة واحدة ونبداو!',
                          showPhrase: true,
                        ),
                        const SizedBox(width: AppSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'نركّبلك القعدة!',
                                style: AppType.headline.copyWith(
                                  color: AppColors.jasmine,
                                  fontSize: 24,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'اختار الوقت والجماعة، وأنا نركّبلك القعدة محطة بعد محطة.',
                                style: AppType.bodySmall.copyWith(
                                  color:
                                      AppColors.jasmine.withValues(alpha: 0.84),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          Text(
            'قدّاش عندكم وقت؟',
            style: AppType.sectionTitle.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              for (final minutes in quickPartyDurations)
                QaadaSelectionPop(
                  selected: _minutes == minutes,
                  child: ChoiceChip(
                    label: Text(
                      minutes >= 11 ? '$minutes دقيقة' : '$minutes دقائق',
                      style: AppType.bodyStrong.copyWith(
                        color: _minutes == minutes
                            ? AppColors.primaryDeep
                            : AppColors.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    selected: _minutes == minutes,
                    selectedColor: AppColors.accentGold,
                    backgroundColor: AppColors.surfaceRaised,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: _minutes == minutes
                            ? AppColors.accentGold
                            : AppColors.outline,
                        width: 1.5,
                      ),
                    ),
                    onSelected: (_) => _choose(minutes: minutes),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Text(
            'قدّاش لاعب؟',
            style: AppType.sectionTitle.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.sm,
            runSpacing: AppSpace.sm,
            children: [
              for (var players = quickPartyMinPlayersChoice;
                  players <= quickPartyMaxPlayersChoice;
                  players++)
                QaadaSelectionPop(
                  selected: _players == players,
                  child: ChoiceChip(
                    label: Text(
                      '$players',
                      style: AppType.bodyStrong.copyWith(
                        color: _players == players
                            ? AppColors.primaryDeep
                            : AppColors.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    selected: _players == players,
                    selectedColor: AppColors.accentGold,
                    backgroundColor: AppColors.surfaceRaised,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: _players == players
                            ? AppColors.accentGold
                            : AppColors.outline,
                        width: 1.5,
                      ),
                    ),
                    onSelected: (_) => _choose(players: players),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.xl),
          Text(
            'محطات قعدتكم',
            style: AppType.sectionTitle.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSpace.sm),
          for (var i = 0; i < plan.stations.length; i++)
            _StationRow(
              number: i + 1,
              station: plan.stations[i],
              entranceIndex: i,
            ),
          const SizedBox(height: AppSpace.md),
          Text(
            'حوالي ${plan.estimatedMinutes} دقايق لعب، '
            'وتنجّم تفوّت أي محطة ولا تخرج وقت ما تحب.',
            style: AppType.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: AppSpace.lg),
          BigButton(
            label: 'ابدا القعدة',
            variant: BigButtonVariant.gold,
            icon: Icons.bolt_rounded,
            onPressed: _start,
          ),
        ],
      ),
    );
  }

  Widget _buildStation(BuildContext context) {
    final plan = _plan!;
    final station = plan.stations[_index];
    final look = _looks[station.game]!;
    final total = plan.stations.length;
    return SingleChildScrollView(
      key: ValueKey('quick-party-station-$_index'),
      padding: AppSpace.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: 'المحطة ${_index + 1} من $total',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'المحطة ${_index + 1} من $total',
                  style: AppType.label.copyWith(
                    color: AppColors.onSurfaceMuted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                QaadaAnimatedProgress(
                  value: _index / total,
                  color: AppColors.accentGold,
                  minHeight: 10,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          Center(
            child: QaadaChechiaCompanion(
              size: 84,
              mood: station.phase == QuickPartyPhase.finale
                  ? QaadaChechiaCompanionMood.thinking
                  : QaadaChechiaCompanionMood.cheer,
              phrase:
                  _index == 0 ? 'المحطة الأولى، يلا!' : 'المحطة الجاية جاهزة!',
              showPhrase: true,
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          PaperCard(
            variant: PaperCardVariant.elevated,
            padding: const EdgeInsets.all(AppSpace.xl),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpace.md),
                  decoration: BoxDecoration(
                    color: look.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(look.icon, color: look.color, size: 40),
                ),
                const SizedBox(height: AppSpace.md),
                Text(
                  _index == 0 ? 'المحطة الأولى' : 'المحطة الجاية',
                  style: AppType.label.copyWith(
                    color: look.color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  look.title,
                  textAlign: TextAlign.center,
                  style: AppType.headline.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  look.how,
                  textAlign: TextAlign.center,
                  style: AppType.body.copyWith(color: AppColors.onSurface),
                ),
                const SizedBox(height: AppSpace.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpace.sm,
                  children: [
                    _InfoPill(
                      icon: Icons.local_fire_department_rounded,
                      label: station.phaseLabel,
                    ),
                    _InfoPill(
                      icon: Icons.schedule_rounded,
                      label: 'حوالي ${station.estimatedMinutes} دقايق',
                    ),
                    if (station.isEncore)
                      const _InfoPill(
                        icon: Icons.replay_rounded,
                        label: 'جولة أخرى بكروت جديدة',
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            'كي تكمّل المحطة، ارجع لهنا باش نكملو للمحطة اللي بعدها.',
            textAlign: TextAlign.center,
            style: AppType.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
          ),
          const SizedBox(height: AppSpace.lg),
          BigButton(
            label: 'ابدا المحطة',
            variant: BigButtonVariant.gold,
            icon: Icons.play_arrow_rounded,
            onPressed: _playStation,
          ),
          const SizedBox(height: AppSpace.sm),
          QaadaPressable(
            haptic: true,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
                ),
                textStyle: AppType.button,
              ),
              onPressed: _skipStation,
              child: const Text('فوّت المحطة'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(BuildContext context) {
    final plan = _plan!;
    final played = _results.where((result) => result == true).length;
    final skipped = _results.where((result) => result == false).length;
    final elapsedMinutes = _clock.elapsed.inMinutes;
    return Stack(
      key: const ValueKey('quick-party-summary'),
      children: [
        SingleChildScrollView(
          padding: AppSpace.page,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: QaadaChechiaCompanion(
                  size: 96,
                  mood: QaadaChechiaCompanionMood.celebrate,
                  phrase: 'قعدة تكملت، يعطيكم الصحة!',
                  showPhrase: true,
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              Text(
                _finishedEarly ? 'وقّفنا هنا، أما الجوّ صار!' : 'وفات القعدة!',
                textAlign: TextAlign.center,
                style: AppType.headline.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: AppSpace.sm),
              Text(
                'لعبتو $played محطة'
                '${skipped > 0 ? ' وفوّتو $skipped' : ''}'
                '${elapsedMinutes > 0 ? ' في حوالي $elapsedMinutes دقايق' : ''}.',
                textAlign: TextAlign.center,
                style: AppType.body.copyWith(color: AppColors.onSurface),
              ),
              const SizedBox(height: AppSpace.xl),
              for (var i = 0; i < plan.stations.length; i++)
                _StationRow(
                  number: i + 1,
                  station: plan.stations[i],
                  entranceIndex: i,
                  result: _results[i],
                ),
              const SizedBox(height: AppSpace.lg),
              BigButton(
                label: 'قعدة أخرى',
                variant: BigButtonVariant.gold,
                icon: Icons.replay_rounded,
                onPressed: _restart,
              ),
              const SizedBox(height: AppSpace.sm),
              QaadaPressable(
                haptic: true,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.md),
                      ),
                    ),
                    textStyle: AppType.button,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('ارجع للرئيسية'),
                ),
              ),
            ],
          ),
        ),
        const Positioned.fill(
          child: IgnorePointer(child: ConfettiBurst(trigger: true)),
        ),
      ],
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.onSurfaceMuted),
          const SizedBox(width: AppSpace.xs),
          Text(
            label,
            style: AppType.label.copyWith(color: AppColors.onSurface),
          ),
        ],
      ),
    );
  }
}

class _StationRow extends StatelessWidget {
  const _StationRow({
    required this.number,
    required this.station,
    required this.entranceIndex,
    this.result,
  });

  final int number;
  final QuickPartyStation station;
  final int entranceIndex;

  /// null في المعاينة ولا محطة ما وصلنالهاش، true تلعبت، false تفوّتت.
  final bool? result;

  @override
  Widget build(BuildContext context) {
    final look = _looks[station.game]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: PaperCard(
        entranceIndex: entranceIndex,
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: look.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(look.icon, color: look.color, size: AppIconSize.md),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$number. ${look.title}'
                    '${station.isEncore ? ' (جولة أخرى)' : ''}',
                    style: AppType.bodyStrong.copyWith(
                      color: AppColors.onSurface,
                    ),
                  ),
                  Text(
                    '${station.phaseLabel} • حوالي '
                    '${station.estimatedMinutes} دقايق',
                    style: AppType.label.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (result != null)
              Icon(
                result! ? Icons.check_circle_rounded : Icons.skip_next_rounded,
                color: result! ? AppColors.success : AppColors.onSurfaceMuted,
                semanticLabel: result! ? 'تلعبت' : 'تفوّتت',
              ),
          ],
        ),
      ),
    );
  }
}
