import '../flutter_material.dart';

import '../data/game_rules.dart';
import '../games/daily_challenge_screen.dart';
import '../games/game_ui.dart';
import '../games/games_hub_screen.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/fun_motion.dart';
import '../widgets/game_rule_view.dart';

class _RuleEntry {
  const _RuleEntry({
    required this.id,
    required this.rule,
    required this.icon,
    required this.color,
    required this.build,
  });

  final String id;
  final GameRuleInfo rule;
  final IconData icon;
  final Color color;
  final Widget Function() build;
}

List<_RuleEntry> _buildRuleEntries() {
  final entries = <_RuleEntry>[];
  for (final category in hubCategories) {
    for (final game in category.games) {
      entries.add(
        _RuleEntry(
          id: game.id,
          rule: gameRuleFor(id: game.id, title: game.title),
          icon: game.icon,
          color: category.color,
          build: game.build,
        ),
      );
    }
  }
  entries.add(
    _RuleEntry(
      id: dailyChallengeGameIdForRules,
      rule: gameRuleFor(id: dailyChallengeGameIdForRules),
      icon: Icons.today_rounded,
      color: AppColors.accentGold,
      build: () => const DailyChallengeScreen(),
    ),
  );
  return entries;
}

/// معرّف تحدي اليوم في صفحة القواعد (نفس المعرّف في game_results).
const String dailyChallengeGameIdForRules = 'daily_challenge';

bool _matchesQuery(_RuleEntry entry, String query) {
  if (query.isEmpty) return true;
  final haystack = [
    entry.rule.title,
    entry.rule.summary,
    entry.rule.players,
    entry.rule.duration,
    ...entry.rule.steps,
    ...entry.rule.tips,
  ].join(' ').toLowerCase();
  return query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .every(haystack.contains);
}

/// صفحة «كيفاش نلعبو؟»: بحث في القواعد + بطاقة لكل لعبة مع زر بدء مباشر.
class GameRulesPage extends StatefulWidget {
  const GameRulesPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<GameRulesPage> createState() => _GameRulesPageState();
}

class _GameRulesPageState extends State<GameRulesPage> {
  late final List<_RuleEntry> _entries = _buildRuleEntries();
  late final TextEditingController _search =
      TextEditingController(text: widget.initialQuery);
  late String _query = widget.initialQuery.trim();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(_RuleEntry entry) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(builder: (_) => entry.build()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final back = directionalBackIcon(Directionality.of(context));
    final filtered = [
      for (final entry in _entries)
        if (_matchesQuery(entry, _query)) entry,
    ];
    return Scaffold(
      body: AnimatedBackground(
        gradient: AppGradients.surface,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  AppSpace.md,
                  AppSpace.lg,
                  0,
                ),
                child: Row(
                  children: [
                    QaadaPressable(
                      haptic: true,
                      child: IconButton.filledTonal(
                        tooltip: 'رجوع',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(back, textDirection: TextDirection.ltr),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'كيفاش نلعبو؟',
                              style: AppType.appBar.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              'قواعد الألعاب الكل في بلاصة وحدة',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.bodySmall.copyWith(
                                color: AppColors.onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    const QaadaChechiaCompanion(
                      size: 44,
                      mood: QaadaChechiaCompanionMood.thinking,
                      phrases: ['اقرا وابدأ!', 'شنوة تلعب؟'],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  AppSpace.md,
                  AppSpace.lg,
                  AppSpace.sm,
                ),
                child: TextField(
                  key: const ValueKey<String>('rules-search'),
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'قلّب على لعبة ولا قاعدة…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'امسح البحث',
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: AppColors.surfaceRaised,
                    contentPadding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.md,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: const BorderSide(color: AppColors.outline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: const BorderSide(color: AppColors.outline),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  0,
                  AppSpace.lg,
                  AppSpace.xs,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    _query.isEmpty
                        ? '${_entries.length} لعبة وقاعدة'
                        : '${filtered.length} نتيجة لـ«$_query»',
                    style: AppType.label.copyWith(
                      color: AppColors.onSurfaceMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpace.xl),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.search_off_rounded,
                                size: 56,
                                color: AppColors.onSurfaceMuted,
                              ),
                              const SizedBox(height: AppSpace.sm),
                              Text(
                                'ما لقيناش قاعدة بهالكلمة. جرّب «ذيب» ولا «تريفيا».',
                                textAlign: TextAlign.center,
                                style: AppType.body.copyWith(
                                  color: AppColors.onSurfaceMuted,
                                ),
                              ),
                              const SizedBox(height: AppSpace.md),
                              TextButton(
                                onPressed: () {
                                  _search.clear();
                                  setState(() => _query = '');
                                },
                                child: const Text('امسح البحث'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppSpace.lg,
                          AppSpace.xs,
                          AppSpace.lg,
                          AppSpace.xl,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpace.md),
                        itemBuilder: (context, index) => _RuleCard(
                          entry: filtered[index],
                          onStart: () => _open(filtered[index]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.entry, required this.onStart});

  final _RuleEntry entry;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final foreground = entry.color == AppColors.accentGold
        ? AppColors.onAccentGold
        : AppColors.onPrimary;
    return PaperCard(
      key: ValueKey<String>('rule-card-${entry.id}'),
      animateEntrance: false,
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: entry.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(entry.icon, color: entry.color, size: 26),
              ),
              const SizedBox(width: AppSpace.sm),
              Expanded(
                child: Text(
                  entry.rule.title,
                  style: AppType.sectionTitle.copyWith(
                    color: AppColors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          GameRuleView(rule: entry.rule),
          const SizedBox(height: AppSpace.sm),
          BigButton(
            key: ValueKey<String>('rules-start-${entry.id}'),
            label: 'ابدأ اللعبة',
            color: entry.color,
            foreground: foreground,
            icon: directionalForwardIcon(Directionality.of(context)),
            iconTextDirection: TextDirection.ltr,
            iconPosition: IconPosition.end,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
