import 'package:flutter/material.dart';

import '../data/game_launchers.dart';
import '../data/game_rules.dart';
import '../games/game_ui.dart';
import '../theme.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/category_tabs.dart';
import '../widgets/fun_motion.dart';

/// صفحة قواعد الألعاب: كل الأصناف والـ16 لعبة، مع خطوات اللعب والنصيحة.
class GameRulesScreen extends StatefulWidget {
  const GameRulesScreen({
    super.key,
    this.initialCategory = 0,
    this.initialGameTitle,
  });

  final int initialCategory;
  final String? initialGameTitle;

  @override
  State<GameRulesScreen> createState() => _GameRulesScreenState();
}

class _GameRulesScreenState extends State<GameRulesScreen> {
  late int _category;
  late final PageController _controller;
  late final List<ScrollController> _scrollControllers;
  late final TextEditingController _searchController;
  final GlobalKey _highlightKey = GlobalKey();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    final target = widget.initialGameTitle;
    _category = target == null
        ? widget.initialCategory.clamp(0, ruleCategories.length - 1)
        : ruleCategoryIndexForGame(target);
    _controller = PageController(initialPage: _category);
    _scrollControllers = [
      for (var i = 0; i < ruleCategories.length; i++) ScrollController(),
    ];
    if (target != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final cardContext = _highlightKey.currentContext;
        if (cardContext != null) {
          Scrollable.ensureVisible(
            cardContext,
            alignment: 0.06,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    for (final controller in _scrollControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _selectCategory(int index) {
    if (index == _category) return;
    setState(() => _category = index);
    _controller.animateToPage(
      index,
      duration: context.motionDuration(const Duration(milliseconds: 300)),
      curve: Curves.easeOutQuint,
    );
  }

  @override
  Widget build(BuildContext context) {
    final back = directionalBackIcon(Directionality.of(context));
    return Scaffold(
      backgroundColor: AppColors.primaryDeep,
      body: AnimatedBackground(
        gradient: AppGradients.night,
        patternOpacity: 0.24,
        showSprigs: false,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  AppSpace.sm,
                  AppSpace.lg,
                  0,
                ),
                child: Row(
                  children: [
                    QaadaPressable(
                      haptic: true,
                      child: IconButton(
                        tooltip: 'رجوع',
                        onPressed: () => Navigator.of(context).maybePop(),
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.jasmine.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.jasmine.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Icon(
                            back,
                            size: 20,
                            color: AppColors.jasmine,
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'قواعد الألعاب',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.appBar.copyWith(
                              color: AppColors.jasmine,
                              fontSize: 26,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            'كل لعبة وكيفاش تتلعب',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.label.copyWith(
                              color: AppColors.jasmine.withValues(alpha: 0.72),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.accentGold.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.accentGold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Icon(
                        Icons.menu_book_rounded,
                        color: AppColors.accentGold,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.lg,
                ),
                child: _SearchField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  onClear: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.lg,
                ),
                child: QaadaCategoryTabs(
                  tabs: [
                    for (final category in ruleCategories)
                      QaadaCategoryTab(
                        title: category.title,
                        icon: category.icon,
                        color: category.color,
                      ),
                  ],
                  selected: _category,
                  onSelected: _selectCategory,
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  child: Container(
                    color: AppColors.surface,
                    child: _buildBody(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _matches(GameRule rule) {
    final query = _query;
    if (query.isEmpty) return true;
    final haystack = [
      rule.title,
      rule.subtitle,
      rule.tip,
      ...rule.steps,
      for (final stat in rule.stats) '${stat.$1} ${stat.$2}',
    ].join(' ');
    return haystack.contains(query);
  }

  Widget _buildBody() {
    if (_query.isNotEmpty) {
      final results = <(GameRule, Color)>[
        for (final category in ruleCategories)
          for (final rule in category.games)
            if (_matches(rule)) (rule, category.color),
      ];
      if (results.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.search_off_rounded,
                  size: 44,
                  color: AppColors.onSurfaceMuted,
                ),
                const SizedBox(height: 10),
                Text(
                  'ما لقيناش لعبة فيها «$_query»',
                  textAlign: TextAlign.center,
                  style: AppType.title.copyWith(
                    color: AppColors.primaryDeep,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'جرّب كلمة أخرى ولا قلّب في الأصناف.',
                  textAlign: TextAlign.center,
                  style: AppType.bodySmall.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.lg,
          AppSpace.md,
          AppSpace.lg,
          AppSpace.xl,
        ),
        children: [
          for (final (rule, color) in results) ...[
            _RuleCard(rule: rule, color: color, highlighted: false),
            const SizedBox(height: AppSpace.sm + 2),
          ],
        ],
      );
    }
    return PageView.builder(
      controller: _controller,
      itemCount: ruleCategories.length,
      onPageChanged: (index) {
        if (index != _category) {
          setState(() => _category = index);
        }
      },
      itemBuilder: (context, index) => _CategoryRulesPage(
        category: ruleCategories[index],
        controller: _scrollControllers[index],
        highlightedTitle: widget.initialGameTitle,
        highlightKey: _highlightKey,
        showQuickRules: index == 0,
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppType.bodyStrong.copyWith(
        color: AppColors.onSurface,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: 'قلّب على لعبة ولا قاعدة…',
        hintStyle: AppType.bodySmall.copyWith(
          color: AppColors.onSurfaceMuted,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.primary,
          size: 20,
        ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'امسح البحث',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
        isDense: true,
        filled: true,
        fillColor: AppColors.surfaceRaised,
        contentPadding: const EdgeInsetsDirectional.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }
}

class _CategoryRulesPage extends StatelessWidget {
  const _CategoryRulesPage({
    required this.category,
    required this.controller,
    required this.highlightedTitle,
    required this.highlightKey,
    required this.showQuickRules,
  });

  final RuleCategory category;
  final ScrollController controller;
  final String? highlightedTitle;
  final GlobalKey highlightKey;
  final bool showQuickRules;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpace.lg,
        AppSpace.md,
        AppSpace.lg,
        AppSpace.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(category.icon, color: category.color, size: 21),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.title,
                      style: AppType.headline.copyWith(
                        color: AppColors.primaryDeep,
                        fontSize: 21,
                      ),
                    ),
                    Text(
                      category.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.bodySmall.copyWith(
                        color: AppColors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (showQuickRules) ...[
            const SizedBox(height: AppSpace.md),
            const _QuickRulesCard(),
          ],
          const SizedBox(height: AppSpace.md),
          for (final rule in category.games) ...[
            _RuleCard(
              key: highlightedTitle == rule.title ? highlightKey : null,
              rule: rule,
              color: category.color,
              highlighted: highlightedTitle == rule.title,
            ),
            const SizedBox(height: AppSpace.sm + 2),
          ],
        ],
      ),
    );
  }
}

class _QuickRulesCard extends StatelessWidget {
  const _QuickRulesCard();

  static const _items = [
    ('اشرح', 'وصّف الكلمة بلا ما تقولها ولا الكلمات الممنوعة.'),
    ('خمّن', 'الفريق يخمّن قبل ما يخلص الوقت.'),
    ('لمّ النقاط', 'صحيح +1، فوّت −1، قالها −1 لفريقك و+1 للخصم.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppElevation.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: AppColors.accentGold,
              ),
              const SizedBox(width: 6),
              Text(
                'أساس ألعاب الشرح والتخمين',
                style: AppType.label.copyWith(
                  color: AppColors.primaryDeep,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.accentGold.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    textDirection: TextDirection.ltr,
                    style: AppType.label.copyWith(
                      color: AppColors.primaryDeep,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${_items[i].$1}: ',
                          style: AppType.label.copyWith(
                            color: AppColors.primaryDeep,
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                          ),
                        ),
                        TextSpan(
                          text: _items[i].$2,
                          style: AppType.bodySmall.copyWith(
                            color: AppColors.onSurface,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    super.key,
    required this.rule,
    required this.color,
    required this.highlighted,
  });

  final GameRule rule;
  final Color color;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlighted ? color : AppColors.outline,
          width: highlighted ? 2 : 1,
        ),
        boxShadow: AppElevation.level1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.16),
                      color.withValues(alpha: 0.06),
                    ],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: color.withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(rule.icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.title.copyWith(
                        color: AppColors.primaryDeep,
                        fontSize: 18.5,
                        fontWeight: FontWeight.w900,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rule.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.bodySmall.copyWith(
                        color: AppColors.onSurfaceMuted,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        for (final stat in rule.stats)
                          Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSunken
                                  .withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${stat.$1} ${stat.$2}',
                              style: AppType.label.copyWith(
                                color: AppColors.onSurfaceMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surfaceSunken.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'كيفاش تتلعب؟',
                  style: AppType.label.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 6),
                for (var i = 0; i < rule.steps.length; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${i + 1}',
                          textDirection: TextDirection.ltr,
                          style: AppType.label.copyWith(
                            color: color,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rule.steps[i],
                          style: AppType.bodySmall.copyWith(
                            color: AppColors.onSurface,
                            fontSize: 12.8,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_rounded,
                size: 15,
                color: color.withValues(alpha: 0.9),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'نصيحة: ${rule.tip}',
                  style: AppType.label.copyWith(
                    color: AppColors.onSurfaceMuted,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          if (buildGameByTitle(rule.title) != null) ...[
            const SizedBox(height: 10),
            BigButton(
              label: 'ابدأ اللعبة',
              icon: Icons.play_arrow_rounded,
              height: 46,
              color: color,
              foreground: color == AppColors.accentGold
                  ? AppColors.primaryDeep
                  : AppColors.onPrimary,
              onPressed: () {
                final screen = buildGameByTitle(rule.title);
                if (screen == null) return;
                Navigator.of(context).push(
                  QaadaPageRoute<void>(builder: (_) => screen),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
