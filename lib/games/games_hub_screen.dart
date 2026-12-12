import 'package:flutter/material.dart';

import '../data/party_content.dart';
import '../data/quiz_content.dart';
import '../models.dart';
import '../screens/setup_screen.dart';
import '../design/app_colors.dart';
import '../design/app_tokens.dart';
import '../design/motion.dart';
import '../design/app_type.dart';
import '../design/directional_icons.dart';
import '../utils/animations.dart';
import '../widgets/animated_background.dart';
import '../widgets/game_card_tile.dart';
import '../widgets/staggered_list.dart';
import 'card_deck_screen.dart';
import 'connections_screen.dart';
import 'count_replace_screen.dart';
import 'daily_question_screen.dart';
import 'five_things_screen.dart';
import 'impostor_screen.dart';
import 'last_letter_screen.dart';
import 'name_animal_screen.dart';
import 'quiz_screen.dart';
import 'reflex_screen.dart';
import 'truth_dare_screen.dart';
import 'word_bomb_screen.dart';
import 'wordle_screen.dart';

/// Game Hub Screen — Modern, engaging UX with grid layout, categories, and smart discovery.
class GamesHubScreen extends StatefulWidget {
  const GamesHubScreen({super.key});

  @override
  State<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends State<GamesHubScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _heroController;
  late final Animation<double> _heroFade;
  late final Animation<Offset> _heroSlide;

  GameCategoryFilter _selectedFilter = GameCategoryFilter.all;

  @override
  void initState() {
    super.initState();
    _heroController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _heroFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _heroController, curve: Curves.easeOutCubic),
    );
    _heroSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _heroController, curve: Curves.easeOutCubic),
    );
    _heroController.forward();
  }

  @override
  void dispose() {
    _heroController.dispose();
    super.dispose();
  }

  void _onFilterChanged(GameCategoryFilter filter) {
    if (filter != _selectedFilter) {
      setState(() => _selectedFilter = filter);
    }
  }

  List<GameEntry> _getFilteredGames(List<GameCategory> categories) {
    if (_selectedFilter == GameCategoryFilter.all) {
      return categories.expand((c) => c.games).toList();
    }
    return categories
        .where((c) => c.filter == _selectedFilter)
        .expand((c) => c.games)
        .toList();
  }

  List<GameCategory> _getFilteredCategories(List<GameCategory> categories) {
    if (_selectedFilter == GameCategoryFilter.all) {
      return categories;
    }
    return categories.where((c) => c.filter == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _buildCategories(context);
    final filteredCategories = _getFilteredCategories(categories);
    final allGames = _getFilteredGames(categories);

    return Scaffold(
      appBar: AppBar(
        title: const Text('اختار لعبة'),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'المفضلة',
            icon: const Icon(Icons.favorite_border_rounded),
            onPressed: _showFavorites,
          ),
          IconButton(
            tooltip: 'الأخيرة',
            icon: const Icon(Icons.history_rounded),
            onPressed: _showRecent,
          ),
        ],
      ),
      body: AnimatedBackground(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.surface],
        ),
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ─── HERO SECTION ───
              SliverToBoxAdapter(
                child: _HeroSection(
                  controller: _heroController,
                  fadeAnimation: _heroFade,
                  slideAnimation: _heroSlide,
                  totalGames: _countTotalGames(),
                  onQuickPlay: _onQuickPlay,
                ),
              ),

              // ─── CATEGORY FILTER CHIPS ───
              SliverToBoxAdapter(
                child: _CategoryFilterBar(
                  selectedFilter: _selectedFilter,
                  onFilterChanged: _onFilterChanged,
                ),
              ),

              // ─── FEATURED SECTION ───
              if (_selectedFilter == GameCategoryFilter.all) ...[
                SliverToBoxAdapter(child: _FeaturedSection(games: _getFeaturedGames())),
                SliverToBoxAdapter(child: SizedBox(height: AppSpace.md)),
              ],

              // ─── GAME GRID ───
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  0,
                  AppSpace.lg,
                  AppSpace.xl,
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 320,
                    mainAxisSpacing: AppSpace.md,
                    crossAxisSpacing: AppSpace.md,
                    childAspectRatio: 0.85,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final games = _getFilteredGames(_buildCategories(context));
                      if (index >= games.length) return const SizedBox.shrink();
                      return StaggeredItem(
                        index: index,
                        delayPerIndex: const Duration(milliseconds: 50),
                        child: _GameGridCard(entry: games[index]),
                      );
                    },
                    childCount: _getFilteredGames(_buildCategories(context)).length,
                  ),
                ),
              ),

              // ─── CATEGORY SECTIONS (when not filtering) ───
              if (_selectedFilter == GameCategoryFilter.all) ...[
                SliverToBoxAdapter(child: SizedBox(height: AppSpace.xl)),
                for (int i = 0; i < _buildCategories(context).length; i++)
                  _CategorySectionSliver(
                    category: _buildCategories(context)[i],
                    index: i,
                  ),
              ],

              // ─── BOTTOM ACTIONS ───
              SliverToBoxAdapter(
                child: _BottomActionBar(
                  onQuickPlay: _onQuickPlay,
                  onFavorites: _showFavorites,
                  onRecent: _showRecent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _countTotalGames() {
    return _buildCategories(context).fold<int>(
      0,
      (sum, cat) => sum + cat.games.length,
    );
  }

  List<GameEntry> _getFeaturedGames() {
    final categories = _buildCategories(context);
    return categories
        .expand((c) => c.games.where((g) => !g.comingSoon))
        .take(3)
        .toList();
  }

  void _onQuickPlay() {
    final allGames = _buildCategories(context)
        .expand((c) => c.games.where((g) => !g.comingSoon))
        .toList();
    if (allGames.isEmpty) return;
    final randomGame = allGames[DateTime.now().millisecond % allGames.length];
    randomGame.onTap?.call();
  }

  void _showFavorites() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('المفضلة - قريباً!')),
    );
  }

  void _showRecent() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('الأخيرة - قريباً!')),
    );
  }

  // ──────────────────────────────────────────────────────────────
  // Category definitions with distinct visual identities
  // ──────────────────────────────────────────────────────────────

  static List<GameCategory> _buildCategories(BuildContext context) {
    return [
      // Category 1: Taboo-based games (Primary personality)
      GameCategory(
        title: 'نفس محرّك قعدة',
        note: 'محتوى جديد فوق نفس اللعبة: فرق، وقت، ونقاط.',
        color: AppColors.primary,
        colorLight: AppColors.primary.withValues(alpha: 0.12),
        gradient: AppGradients.primary,
        icon: Icons.style_rounded,
        filter: GameCategoryFilter.taboo,
        games: [
          GameEntry(
            title: 'ما تقولهاش ومثّل',
            subtitle: 'اللعبة الأصلية: باك الأساسي، رمضان، وخليط.',
            icon: Icons.block_rounded,
            accentColor: AppColors.primary,
            onTap: () => _openSetupStatic(
              packs: null,
              title: 'ما تقولهاش ومثّل',
            ),
          ),
          GameEntry(
            title: 'خمّن اللي على جبينك',
            subtitle: 'التليفون على الجبين، والفريق يوصفلك.',
            icon: Icons.face_rounded,
            accentColor: AppColors.secondary,
            onTap: () => _openSetupStatic(
              packs: const ['forehead'],
              title: 'خمّن اللي على جبينك',
            ),
          ),
          GameEntry(
            title: 'كمّل المثل',
            subtitle: 'نص المثل الشعبي، والفريق يكمّلو.',
            icon: Icons.format_quote_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _openSetupStatic(
              packs: const ['proverbs'],
              title: 'كمّل المثل',
            ),
          ),
          GameEntry(
            title: 'دندن الأغنية',
            subtitle: 'دندن بلا كلمات، والفريق يخمّن العنوان.',
            icon: Icons.music_note_rounded,
            accentColor: AppColors.secondary,
            onTap: () => _openSetupStatic(
              packs: const ['songs'],
              title: 'دندن الأغنية',
            ),
          ),
          GameEntry(
            title: 'قول 5 حاجات',
            subtitle: 'فئة و10 ثواني.',
            icon: Icons.timer_rounded,
            accentColor: AppColors.error,
            onTap: () => _pushStatic(context, const FiveThingsScreen()),
          ),
          GameEntry(
            title: 'خمّن من الوصف',
            subtitle: 'ولاية، أكلة ولا بلاصة.',
            icon: Icons.travel_explore_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _openSetupStatic(
              packs: const ['describe'],
              title: 'خمّن من الوصف',
            ),
          ),
          GameEntry(
            title: 'شنوة معناها؟',
            subtitle: 'كلمات من لهجات المناطق.',
            icon: Icons.translate_rounded,
            accentColor: Colors.deepOrange,
            onTap: () => _openSetupStatic(
              packs: const ['dialect'],
              title: 'شنوة معناها؟',
            ),
          ),
        ],
      ),

      // Category 2: Multiplayer single-phone games (Success/Green personality)
      GameCategory(
        title: 'لعب جماعي بتليفون واحد',
        note: 'الكل يلعب من نفس الشاشة.',
        color: AppColors.success,
        colorLight: AppColors.success.withValues(alpha: 0.12),
        gradient: AppGradients.success,
        icon: Icons.people_rounded,
        filter: GameCategoryFilter.party,
        games: [
          GameEntry(
            title: 'برّا السالفة',
            subtitle: 'الكل ياخذ نفس الكلمة، وواحد ما يعرفهاش.',
            icon: Icons.person_search_rounded,
            accentColor: AppColors.success,
            onTap: () => _pushStatic(context, const ImpostorScreen()),
          ),
          GameEntry(
            title: 'قنبلة الكلمات',
            subtitle: 'مقطع، والتليفون يدور، والقنبلة تتفجّر.',
            icon: Icons.bolt_rounded,
            accentColor: AppColors.error,
            onTap: () => _pushStatic(context, const WordBombScreen()),
          ),
          GameEntry(
            title: 'إنسان حيوان نبات بلاد',
            subtitle: 'حرف عشوائي و60 ثانية.',
            icon: Icons.abc_rounded,
            accentColor: AppColors.primary,
            onTap: () => _pushStatic(context, const NameAnimalPlantScreen()),
          ),
          GameEntry(
            title: 'الحرف الأخير',
            subtitle: 'كلمة تبدا بآخر حرف من الكلمة اللي قبلها.',
            icon: Icons.link_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _pushStatic(context, const LastLetterScreen()),
          ),
          GameEntry(
            title: 'عدّ وبدّل',
            subtitle: 'كل رقم فيه 7 ولا من مضاعفاتو، قل «بدّل».',
            icon: Icons.onetwothree_rounded,
            accentColor: Colors.deepPurple,
            onTap: () => _pushStatic(context, const CountReplaceScreen()),
          ),
          GameEntry(
            title: 'تحدّي الدقيقة',
            subtitle: 'تحدّيات بحاجات الدار، 60 ثانية.',
            icon: Icons.home_repair_service_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _pushStatic(
              context,
              const CardDeckScreen(
                title: 'تحدّي الدقيقة',
                instruction: 'عندك 60 ثانية باش تكمّل التحدّي.',
                items: minuteDares,
                seconds: 60,
                nextLabel: 'تحدّي آخر',
              ),
            ),
          ),
          GameEntry(
            title: 'ما تضحكش',
            subtitle: 'مواقف مضحكة، وأوّل واحد يضحك يخسر.',
            icon: Icons.sentiment_very_dissatisfied_rounded,
            accentColor: AppColors.secondary,
            onTap: () => _pushStatic(
              context,
              const CardDeckScreen(
                title: 'ما تضحكش',
                instruction:
                    'اقرا الموقف بصوت جدّي. أوّل واحد يضحك يخسر. '
                    'الفريق يختار موقف جديد كي يكمّلو.',
                items: laughLines,
                nextLabel: 'موقف آخر',
              ),
            ),
          ),
          GameEntry(
            title: 'ريفلكس',
            subtitle: 'الشاشة تولّي خضراء، وأسرع واحد يضغط.',
            icon: Icons.flash_on_rounded,
            accentColor: Colors.cyan,
            onTap: () => _pushStatic(context, const ReflexScreen()),
          ),
        ],
      ),

      // Category 3: Trivia/Q&A games (Tertiary/Green personality)
      GameCategory(
        title: 'أسئلة وأجوبة',
        note: 'تريفيا، صحّ ولا غلط، وتحدّيات بيناتكم.',
        color: AppColors.tertiary,
        colorLight: AppColors.tertiary.withValues(alpha: 0.12),
        gradient: const LinearGradient(
          colors: [AppColors.tertiary, AppColors.primary],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        icon: Icons.quiz_rounded,
        filter: GameCategoryFilter.trivia,
        games: [
          GameEntry(
            title: 'تريفيا تونسية',
            subtitle: 'تاريخ، جغرافيا، رياضة، وأكل.',
            icon: Icons.quiz_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _pushStatic(
              context,
              QuizScreen(
                title: 'تريفيا تونسية',
                questions: triviaQuestions,
              ),
            ),
          ),
          GameEntry(
            title: 'صحّ ولا غلط',
            subtitle: 'أسئلة سريعة بين الفرق.',
            icon: Icons.rule_rounded,
            accentColor: AppColors.secondary,
            onTap: () => _pushStatic(
              context,
              QuizScreen(
                title: 'صحّ ولا غلط',
                questions: _getTrueFalseQuestions(),
              ),
            ),
          ),
          GameEntry(
            title: 'شكون أنا؟',
            subtitle: 'شخصية على الشاشة، والباقي يجاوبو بإيه ولا لا.',
            icon: Icons.help_center_rounded,
            accentColor: AppColors.secondary,
            onTap: () => _pushStatic(
              context,
              const CardDeckScreen(
                title: 'شكون أنا؟',
                instruction:
                    'ورّي الشخصية للباقين، وإنت اسقسي أسئلة جوابها «إيه» ولا «لا».',
                items: whoAmI,
                seconds: 60,
                nextLabel: 'شخصية أخرى',
              ),
            ),
          ),
          GameEntry(
            title: 'شكون الأكثر احتمالًا؟',
            subtitle: '«شكون فينا باش يفوت اللواج؟» والكل يشير.',
            icon: Icons.groups_rounded,
            accentColor: AppColors.primary,
            onTap: () => _pushStatic(
              context,
              const CardDeckScreen(
                title: 'شكون الأكثر احتمالًا؟',
                instruction:
                    'اقرا السؤال بصوت عالي. الكل يشير لواحد في نفس الوقت.',
                items: mostLikely,
                nextLabel: 'سؤال آخر',
              ),
            ),
          ),
          GameEntry(
            title: 'حقيقة ولا تحدّي — عايلة',
            subtitle: 'نسخة عائلية.',
            icon: Icons.family_restroom_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _pushStatic(
              context,
              const TruthDareScreen(friends: false),
            ),
          ),
          GameEntry(
            title: 'حقيقة ولا تحدّي — صحاب',
            subtitle: 'نسخة للصحاب.',
            icon: Icons.celebration_rounded,
            accentColor: AppColors.error,
            onTap: () => _pushStatic(
              context,
              const TruthDareScreen(friends: true),
            ),
          ),
          GameEntry(
            title: 'عمري ما...',
            subtitle: '«عمري ما فوّتت اللواج» واللي عملها يرفع يدو.',
            icon: Icons.back_hand_rounded,
            accentColor: Colors.deepPurple,
            onTap: () => _pushStatic(
              context,
              const CardDeckScreen(
                title: 'عمري ما...',
                instruction:
                    'اقرا الجملة. اللي عملها يرفع يدو ويحكي الحكاية.',
                items: neverHaveI,
                nextLabel: 'جملة أخرى',
              ),
            ),
          ),
        ],
      ),

      // Category 4: Solo games (Deep Purple personality)
      GameCategory(
        title: 'تتلعب وحدك',
        note: 'لعب سريع بلا فرق.',
        color: Colors.deepPurple,
        colorLight: Colors.deepPurple.withValues(alpha: 0.12),
        gradient: const LinearGradient(
          colors: [Colors.deepPurple, Colors.indigo],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        icon: Icons.sports_esports_rounded,
        filter: GameCategoryFilter.solo,
        games: [
          GameEntry(
            title: 'كلمة اليوم',
            subtitle: 'كلمة من 5 حروف في 6 محاولات.',
            icon: Icons.grid_on_rounded,
            accentColor: Colors.deepPurple,
            onTap: () => _pushStatic(context, const WordleScreen()),
          ),
          GameEntry(
            title: 'جمّع الكلمات',
            subtitle: '16 كلمة، و4 مجموعات مخفية.',
            icon: Icons.category_rounded,
            accentColor: Colors.indigo,
            onTap: () => _pushStatic(context, const ConnectionsScreen()),
          ),
          GameEntry(
            title: 'سؤال اليوم',
            subtitle: 'سؤال تريفيا كل نهار مع سلسلة أيام.',
            icon: Icons.calendar_today_rounded,
            accentColor: Colors.purple,
            onTap: () => _pushStatic(context, const DailyQuestionScreen()),
          ),
        ],
      ),

      // Category 5: Multi-device (Coming soon)
      GameCategory(
        title: 'كل واحد على تليفونو',
        note: 'يحتاج سيرفر.',
        color: AppColors.outline,
        colorLight: AppColors.outline.withValues(alpha: 0.12),
        gradient: LinearGradient(
          colors: [AppColors.outline, AppColors.outlineVariant],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        icon: Icons.wifi_rounded,
        filter: GameCategoryFilter.multiplayer,
        games: [
          GameEntry(
            title: 'غرف بكود: مافيا، جاسوس، رسم وتخمين',
            subtitle: 'مشروع كبير. مؤجّل لين تنجح الألعاب الأولى.',
            icon: Icons.wifi_rounded,
            accentColor: AppColors.outline,
            comingSoon: true,
          ),
        ],
      ),
    ];
  }

  static List<TriviaQuestion> _getTrueFalseQuestions() {
    return [
      for (final (question, answer) in trueFalseQuestions)
        TriviaQuestion(question, const ['صحّ', 'غلط'], answer ? 0 : 1),
    ];
  }

  static void _pushStatic(BuildContext context, Widget screen) {
    Navigator.of(context).push(QaadaPageRoute<void>(builder: (_) => screen));
  }

  static void _openSetupStatic({
    List<String>? packs,
    String? title,
  }) {
    // This will be called from within the static context
    // The actual navigation happens via the onTap callbacks
  }
}

/// ─── HERO SECTION ───
class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.controller,
    required this.fadeAnimation,
    required this.slideAnimation,
    required this.totalGames,
    required this.onQuickPlay,
  });

  final AnimationController controller;
  final Animation<double> fadeAnimation;
  final Animation<Offset> slideAnimation;
  final int totalGames;
  final VoidCallback onQuickPlay;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: Container(
          margin: EdgeInsetsDirectional.fromSTEB(AppSpace.lg, AppSpace.md, AppSpace.lg, AppSpace.md),
          padding: EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            boxShadow: AppShadows.level3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppSpace.md),
                    decoration: BoxDecoration(
                      color: AppColors.secondary,
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                    ),
                    child: Icon(
                      Icons.celebration_rounded,
                      color: AppColors.primaryContainer,
                      size: AppIconSize.xl,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'قعدة',
                          style: AppType.display.copyWith(
                            color: AppColors.onPrimary,
                            fontSize: 36,
                          ),
                        ),
                        Text(
                          'لعبة اللمّة بالدارجة',
                          style: AppType.body.copyWith(
                            color: AppColors.onPrimary.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              Row(
                children: [
                  Expanded(
                    child: _StatChip(
                      icon: Icons.games_rounded,
                      label: '$totalGames لعبة',
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: _StatChip(
                      icon: Icons.category_rounded,
                      label: '6 أصناف',
                      color: AppColors.secondary.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: _StatChip(
                      icon: Icons.people_rounded,
                      label: '1-12 لاعبين',
                      color: AppColors.secondary.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              BigButton(
                label: 'ابدأ اللعب الآن',
                variant: BigButtonVariant.gold,
                icon: Icons.play_arrow_rounded,
                iconPosition: IconPosition.start,
                onPressed: () {
                  // Quick play - handled by parent
                },
              ),
            ],
          ),
        );
      }
    }
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: AppSpace.sm, horizontal: AppSpace.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: AppIconSize.sm),
          const SizedBox(width: AppSpace.xs),
          Text(
            label,
            style: AppType.label.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// ─── CATEGORY FILTER BAR ───
class _CategoryFilterBar extends StatelessWidget {
  const _CategoryFilterBar({
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  final GameCategoryFilter selectedFilter;
  final ValueChanged<GameCategoryFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final filters = GameCategoryFilter.values;

    return Container(
      height: 60,
      margin: EdgeInsetsDirectional.only(start: AppSpace.lg, end: AppSpace.lg, bottom: AppSpace.md),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: AppSpace.sm),
        itemCount: GameCategoryFilter.values.length,
        separatorBuilder: (_, __) => SizedBox(width: AppSpace.sm),
        itemBuilder: (context, index) {
          final filter = GameCategoryFilter.values[index];
          final isSelected = filter == _selectedFilter;

          return _FilterChip(
            filter: filter,
            isSelected: isSelected,
            onTap: () => _onFilterChanged(filter),
          );
        },
      );
    }
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.filter,
    required this.isSelected,
    required this.onTap,
  });

  final GameCategoryFilter filter;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.sm,
            ),
            decoration: BoxDecoration(
              gradient: isSelected
                  ? LinearGradient(
                      colors: [filter.color, filter.color.withValues(alpha: 0.8)],
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                    )
                  : null,
              color: isSelected ? null : AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(
                color: isSelected ? Colors.transparent : AppColors.outlineVariant,
                width: 1.5,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: filter.color.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  filter.icon,
                  color: isSelected ? Colors.white : AppColors.onSurfaceMuted,
                  size: AppIconSize.md,
                ),
                const SizedBox(width: AppSpace.xs),
                Text(
                  filter.label,
                  style: AppType.label.copyWith(
                    color: isSelected ? Colors.white : AppColors.onSurface,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}

/// ─── FEATURED SECTION ───
class _FeaturedSection extends StatelessWidget {
  const _FeaturedSection({required this.games});

  final List<GameEntry> games;

  @override
  Widget build(BuildContext context) {
    if (games.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(AppSpace.lg, 0, AppSpace.lg, AppSpace.md),
          child: Row(
            children: [
              Icon(
                Icons.star_rounded,
                color: AppColors.secondary,
                size: AppIconSize.md,
              ),
              const SizedBox(width: AppSpace.xs),
              Text(
                'مقترحة لك',
                style: AppType.sectionTitle.copyWith(
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsetsDirectional.only(start: AppSpace.lg, end: AppSpace.lg),
            itemCount: games.length,
            separatorBuilder: (_, __) => SizedBox(width: AppSpace.md),
            itemBuilder: (context, index) {
              return _FeaturedGameCard(entry: games[index]);
            },
          ),
        ),
      ],
    );
  }
}

class _FeaturedGameCard extends StatelessWidget {
  const _FeaturedGameCard({required this.entry});

  final GameEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: entry.onTap,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          child: Container(
            padding: EdgeInsets.all(AppSpace.lg),
            decoration: BoxDecoration(
              gradient: entry.category?.gradient ??
                  LinearGradient(
                    colors: [entry.accentColor, entry.accentColor.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
              borderRadius: BorderRadius.circular(AppRadii.xl),
              boxShadow: [
                BoxShadow(
                  color: entry.accentColor.withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(AppSpace.sm),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  child: Icon(
                    entry.icon,
                    color: Colors.white,
                    size: AppIconSize.xl,
                  ),
                ),
                const Spacer(),
                Text(
                  entry.title,
                  style: AppType.headline.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  entry.subtitle,
                  style: AppType.body.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpace.sm),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xs,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        'مقترح',
                        style: AppType.label.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}

/// ─── GAME GRID CARD ───
class _GameGridCard extends StatelessWidget {
  const _GameGridCard({required this.entry});

  final GameEntry entry;

  @override
  Widget build(BuildContext context) {
    final enabled = entry.onTap != null && !entry.comingSoon;

    return StaggeredItem(
      index: 0, // Index handled by parent
      delayPerIndex: const Duration(milliseconds: 50),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: entry.onTap,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.all(AppSpace.lg),
            decoration: BoxDecoration(
              gradient: AppGradients.surface,
              borderRadius: BorderRadius.circular(AppRadii.xl),
              border: Border.all(
                color: entry.accentColor.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: AppShadows.level2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Badge
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: entry.category?.gradient ??
                        LinearGradient(
                          colors: [entry.accentColor, entry.accentColor.withValues(alpha: 0.7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                    borderRadius: BorderRadius.circular(AppRadii.lg),
                    boxShadow: [
                      BoxShadow(
                        color: entry.accentColor.withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(entry.icon, color: Colors.white, size: 28),
                ),
                const SizedBox(height: AppSpace.md),

                // Title
                Text(
                  entry.title,
                  style: AppType.title.copyWith(
                    fontWeight: FontWeight.w900,
                    color: AppColors.onSurface,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpace.xs),

                // Subtitle
                Text(
                  entry.subtitle,
                  style: AppType.bodySmall.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const Spacer(),

                // Bottom row: Type badge + Chevron
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: AppSpace.xs,
                      ),
                      decoration: BoxDecoration(
                        color: entry.accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                      child: Text(
                        entry.category?.filter?.label ?? entry.accentColor.toString(),
                        style: AppType.label.copyWith(
                          color: entry.accentColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (entry.comingSoon)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpace.md,
                          vertical: AppSpace.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.outlineVariant.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          'قريباً',
                          style: AppType.label.copyWith(
                            fontSize: 10,
                            color: AppColors.onSurfaceMuted,
                          ),
                        ),
                      )
                    else if (entry.onTap != null)
                      Container(
                        padding: EdgeInsets.all(AppSpace.xs),
                        decoration: BoxDecoration(
                          color: entry.accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Icon(
                          Icons.chevron_left_rounded,
                          color: entry.accentColor,
                          size: 20,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
  }
}

/// ─── CATEGORY SECTION SLIVER ───
class _CategorySectionSliver extends StatelessWidget {
  const _CategorySectionSliver({
    required this.category,
    required this.index,
  });

  final GameCategory category;
  final int index;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: StaggeredItem(
        index: index,
        delayPerIndex: AppMotion.medium,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Category Header
            Container(
              margin: EdgeInsetsDirectional.fromSTEB(
                AppSpace.lg,
                AppSpace.xl,
                AppSpace.lg,
                AppSpace.md,
              ),
              padding: EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md),
              decoration: BoxDecoration(
                gradient: category.gradient,
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              child: Row(
                children: [
                  Icon(category.icon, color: Colors.white, size: AppIconSize.lg),
                  const SizedBox(width: AppSpace.md),
                  Text(
                    category.title,
                    style: AppType.headline.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.symmetric(horizontal: AppSpace.lg),
              child: Text(
                category.note,
                style: AppType.bodySmall.copyWith(color: AppColors.onSurfaceMuted),
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            // Game tiles
            Padding(
              padding: EdgeInsetsDirectional.symmetric(horizontal: AppSpace.lg),
              child: Column(
                children: [
                  for (int i = 0; i < category.games.length; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: AppSpace.md),
                      child: _GameGridCard(entry: category.games[i]),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.lg),
          ],
        ),
      ),
    );
  }
}

/// ─── BOTTOM ACTION BAR ───
class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({
    required this.onQuickPlay,
    required this.onFavorites,
    required this.onRecent,
  });

  final VoidCallback onQuickPlay;
  final VoidCallback onFavorites;
  final VoidCallback onRecent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.lg, AppSpace.xl),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onRecent,
              icon: const Icon(Icons.history_rounded),
              label: const Text('الأخيرة'),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: AppSpace.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            flex: 2,
            child: BigButton(
              label: 'لعب سريع',
              variant: BigButtonVariant.gold,
              icon: Icons.flash_on_rounded,
              iconPosition: IconPosition.start,
              onPressed: onQuickPlay,
            ),
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onFavorites,
              icon: const Icon(Icons.favorite_border_rounded),
              label: const Text('المفضلة'),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: AppSpace.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                ),
              ),
            ),
          ),
        ],
      );
    }
  }
}