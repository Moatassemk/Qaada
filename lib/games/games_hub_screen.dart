import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/cards.dart';
import '../data/game_favorites.dart';
import '../data/game_stats.dart';
import '../data/packs.dart';
import '../data/party_content.dart';
import '../data/quiz_content.dart';
import '../models.dart';
import '../online/loup_online_screen.dart';
import '../online/online_game_screen.dart';
import '../screens/achievements_screen.dart';
import '../screens/daily_challenge_screen.dart';
import '../screens/game_rules_screen.dart';
import '../screens/print_cards_screen.dart';
import '../screens/round_history_screen.dart';
import '../screens/setup_screen.dart';
import '../theme.dart';
import '../widgets/animated_background.dart';
import '../widgets/category_tabs.dart';
import '../widgets/soft_glow.dart';
import '../widgets/zellij_pattern.dart';
import '../utils/animations.dart';
import '../widgets/fun_motion.dart';
import 'card_deck_screen.dart';
import 'connections_screen.dart';
import 'five_things_screen.dart';
import 'game_ui.dart';
import 'impostor_screen.dart';
import '../loup/loup_screen.dart';
import 'most_likely_screen.dart';
import 'quiz_screen.dart';
import 'reflex_screen.dart';
import 'truth_dare_screen.dart';
import 'word_bomb_screen.dart';
import 'wordle_screen.dart';

/// لعبة واحدة في الهب: بطاقة، مثال، وأرقام حقيقية من الداتا.
class HubGame {
  const HubGame({
    required this.title,
    required this.subtitle,
    required this.example,
    required this.icon,
    required this.stats,
    required this.build,
    this.featured = false,
  });

  final String title;
  final String subtitle;
  final String example;
  final IconData icon;
  final List<(String, String)> stats;
  final Widget Function() build;
  final bool featured;
}

class HubCategory {
  const HubCategory({
    required this.title,
    required this.note,
    required this.icon,
    required this.color,
    required this.games,
  });

  final String title;
  final String note;
  final IconData icon;
  final Color color;
  final List<HubGame> games;
}

Color _onColor(Color color) =>
    color == AppColors.accentGold ? AppColors.primaryDeep : AppColors.onPrimary;

/// محتوى الهب المنتقى: 16 لعبة أساسية برك، مرتّبة حسب الجوّ.
/// الألعاب المخفية محفوظة في الكود والمحتوى، أما ما تظهرش للمستخدم.
final List<HubCategory> hubCategories = [
  HubCategory(
    title: 'اشرح وخمّن',
    note: 'نجوم القعدة: شرح، تمثيل وتخمين.',
    icon: Icons.record_voice_over_rounded,
    color: AppColors.primary,
    games: [
      HubGame(
        title: 'ما تقولهاش',
        subtitle: 'اشرح الكلمة من غير الكلمات الممنوعة.',
        example: '«كسكسي» — ممنوع: سميد، كسكاس، لحم.',
        icon: Icons.record_voice_over_rounded,
        featured: true,
        stats: [
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
          ('كروت', 'تونسية'),
        ],
        build: () => SetupScreen(
          initialPackIds: [basicPack.id],
          initialMode: ChallengeMode.taboo,
          title: 'ما تقولهاش',
        ),
      ),
      HubGame(
        title: 'مثّل',
        subtitle: 'مثّل الموقف من غير ما تحكي حتى كلمة.',
        example: '«تفوتك اللواج» — والباقي يخمّن.',
        icon: Icons.theater_comedy_rounded,
        featured: true,
        stats: [
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
          ('حركة', 'وتمثيل'),
        ],
        build: () => SetupScreen(
          initialPackIds: [basicPack.id],
          initialMode: ChallengeMode.charades,
          title: 'مثّل',
        ),
      ),
      HubGame(
        title: 'على جبينك',
        subtitle: 'الكلمة على جبينك، والفريق يوصفها من غير ما يقولها.',
        example: '«طبيب» — الفريق يوصف وإنت تخمّن.',
        icon: Icons.face_rounded,
        stats: [
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
          ('تخمين', 'سريع'),
        ],
        build: () => SetupScreen(
          initialPackIds: [foreheadPack.id],
          initialMode: ChallengeMode.taboo,
          title: 'على جبينك',
        ),
      ),
      HubGame(
        title: 'كمّل المثل',
        subtitle: 'قول بداية المثل، والفريق يكمّل.',
        example: '«اللي فات… مات.»',
        icon: Icons.format_quote_rounded,
        stats: [
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
          ('تراث', 'تونسي'),
        ],
        build: () => SetupScreen(
          initialPackIds: [proverbsPack.id],
          initialMode: ChallengeMode.taboo,
          title: 'كمّل المثل',
        ),
      ),
      HubGame(
        title: 'دندن الأغنية',
        subtitle: 'دندن اللحن بلا كلمات، والباقي يخمّن.',
        example: '«حماة الحمى» — بلا كلمات.',
        icon: Icons.music_note_rounded,
        stats: [
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
          ('لحن', 'وصوت'),
        ],
        build: () => SetupScreen(
          initialPackIds: [songsPack.id],
          initialMode: ChallengeMode.taboo,
          title: 'دندن الأغنية',
        ),
      ),
    ],
  ),
  HubCategory(
    title: 'قعدة الصحاب',
    note: 'ضحك، أسرار وتصويت مع الجماعة.',
    icon: Icons.celebration_rounded,
    color: AppColors.danger,
    games: [
      HubGame(
        title: 'شكون ما يعرفش؟',
        subtitle: 'واحد ما يعرفش الكلمة، والجماعة تكشفو بالأسئلة.',
        example: 'الكلمة «بحر» — شكون ما يعرفهاش وهو يمثّل؟',
        icon: Icons.visibility_off_rounded,
        featured: true,
        stats: [
          ('5', 'دقايق'),
          ('3–8', 'لاعبين'),
          ('أسئلة', 'وتصويت'),
        ],
        build: () => const ImpostorScreen(),
      ),
      HubGame(
        title: 'ذيب في الحومة',
        subtitle:
            'الذياب مخبّيين وسط الحومة. بالليل ياكلو واحد، وبالنهار تلقاهم بالنقاش والتصويت.',
        example: 'الشوّافة تكشف دور واحد كل ليلة، والحكيمة تنقذ ولا تقتل.',
        icon: Icons.nights_stay_rounded,
        featured: true,
        stats: [
          ('14', 'دور'),
          ('20–40', 'دقيقة'),
          ('6–24', 'لاعبين'),
        ],
        build: () => const LoupGarouScreen(),
      ),
      HubGame(
        title: 'حقيقة ولا تحدّي',
        subtitle: 'اختار عايلة ولا صحاب، وخلي الكارت يقرّر.',
        example: '«آخر كذبة قلتها؟» ولا تحدّي يختارو الفريق.',
        icon: Icons.favorite_rounded,
        stats: [
          ('2–8', 'لاعبين'),
          ('بلا وقت', 'جولات'),
          ('عايلة', 'ولا صحاب'),
        ],
        build: () => const TruthDareScreen(),
      ),
      HubGame(
        title: 'ما تضحكش',
        subtitle: 'اقرا ولا مثّل التحدّي وحافظ على وجهك جدّي.',
        example: 'قول جملة غريبة بصوت مذيع أخبار من غير ما تضحك.',
        icon: Icons.sentiment_neutral_rounded,
        stats: [
          ('30', 'ثانية'),
          ('2+', 'لاعبين'),
          ('تحدّي', 'وضحك'),
        ],
        build: () => CardDeckScreen(
          title: 'ما تضحكش',
          instruction: 'نفّذ الكارت وحاول ما تضحكش حتى يخلص الوقت.',
          items: laughLines,
          seconds: 30,
          judgesVote: true,
        ),
      ),
      HubGame(
        title: 'شكون الأكثر احتمالاً؟',
        subtitle: 'صوّتو على صاحبكم اللي ينطبق عليه السؤال أكثر.',
        example: 'شكون أكثر واحد ينسى مفاتحو؟',
        icon: Icons.how_to_vote_rounded,
        stats: [
          ('تصويت', 'اللعب'),
          ('3+', 'لاعبين'),
          ('ضحك', 'مضمون'),
        ],
        build: () => const MostLikelyScreen(),
      ),
      HubGame(
        title: 'خمسة حوايج',
        subtitle: 'سمّي خمسة في الوقت اللي عندك.',
        example: '«خمسة ألوان» — بسرعة، الوقت يعدّي.',
        icon: Icons.filter_5_rounded,
        stats: [
          ('60', 'ثانية'),
          ('2–8', 'لاعبين'),
          ('سرعة', 'وبديهة'),
        ],
        build: () => const FiveThingsScreen(),
      ),
      HubGame(
        title: 'بومبة الكلمة',
        subtitle: 'قول كلمة فيها المقطع قبل ما تنفجر.',
        example: '«بر» — بريك، بحر، برشا.',
        icon: Icons.timer_rounded,
        stats: [
          ('60', 'ثانية'),
          ('2–8', 'لاعبين'),
          ('حروف', 'ومقاطع'),
        ],
        build: () => const WordBombScreen(),
      ),
    ],
  ),
  HubCategory(
    title: 'ذكاء وسرعة',
    note: 'تريفيا، ألغاز وتحدّي كل نهار.',
    icon: Icons.quiz_rounded,
    color: AppColors.success,
    games: [
      HubGame(
        title: 'تريفيا عامة',
        subtitle: 'تونس والعالم: جغرافيا، علوم، ثقافة ورياضة.',
        example: 'شكون أسّس قرطاج؟ عليسة.',
        icon: Icons.quiz_rounded,
        stats: [
          ('20', 'ثانية'),
          ('2–6', 'لاعبين'),
          ('تونس', 'والعالم'),
        ],
        build: () => QuizScreen(
          title: 'تريفيا عامة',
          questions: triviaQuestions,
        ),
      ),
      HubGame(
        title: 'جمّع الكلمات',
        subtitle: 'أربع مجموعات، وكل مجموعة فيها أربع كلمات.',
        example: 'كلمات البحر، كلمات المطبخ، كلمات العرس.',
        icon: Icons.grid_view_rounded,
        stats: [
          ('5', 'دقايق'),
          ('1+', 'لاعبين'),
          ('أربع', 'مجموعات'),
        ],
        build: () => const ConnectionsScreen(),
      ),
      HubGame(
        title: 'كلمة اليوم',
        subtitle: 'كلمة جديدة كل نهار، ومحاولات محدودة.',
        example: 'كلمة من 5 حروف — عندك 6 محاولات.',
        icon: Icons.grid_on_rounded,
        stats: [
          ('6', 'محاولات'),
          ('1', 'لاعب'),
          ('كلمة', 'كل نهار'),
        ],
        build: () => const WordleScreen(),
      ),
      HubGame(
        title: 'ردّ الفعل',
        subtitle: 'شوف اللون… واضغط بسرعة.',
        example: 'الضو يتبدّل، والسرعة تحكم.',
        icon: Icons.bolt_rounded,
        stats: [
          ('2+', 'لاعبين'),
          ('سرعة', 'التحدّي'),
          ('ألوان', 'وضغط'),
        ],
        build: () => const ReflexScreen(),
      ),
    ],
  ),
];

/// شنوة نلعبو؟ — كاروسيل أصناف، وكل لعبة تفتح بطاقتها.
class GamesHubScreen extends StatefulWidget {
  const GamesHubScreen({super.key});

  @override
  State<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends State<GamesHubScreen> {
  final PageController _controller = PageController();
  int _page = 0;
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    GameFavorites.load();
    GameStats.load();
    GameFavorites.notifier.addListener(_onFavoritesChanged);
  }

  void _onFavoritesChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    GameFavorites.notifier.removeListener(_onFavoritesChanged);
    _controller.dispose();
    super.dispose();
  }

  void _openCategory(int index, [int game = 0]) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(
        builder: (_) => GameDetailScreen(
          category: hubCategories[index],
          initialIndex: game,
        ),
      ),
    );
  }

  void _openRandom(int categoryIndex) {
    final category = hubCategories[categoryIndex];
    final pool = <int>[
      for (var i = 0; i < category.games.length; i++)
        if (!_favoritesOnly || GameFavorites.contains(category.games[i].title))
          i,
    ];
    if (pool.isEmpty) return;
    _openCategory(categoryIndex, pool[math.Random().nextInt(pool.length)]);
  }

  @override
  Widget build(BuildContext context) {
    final back = directionalBackIcon(Directionality.of(context));
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(28),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(gradient: AppGradients.night),
                    child: ZellijPattern(
                      primaryColor: AppColors.zelligeSecondary,
                      secondaryColor: AppColors.primary,
                      opacity: 0.24,
                      tileSize: 78,
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: -70,
                  end: -50,
                  child: SoftGlow(
                    size: 200,
                    color: AppColors.accentGold.withValues(alpha: 0.18),
                  ),
                ),
                PositionedDirectional(
                  bottom: -90,
                  start: -50,
                  child: SoftGlow(
                    size: 200,
                    color: AppColors.primary.withValues(alpha: 0.45),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpace.lg,
                      AppSpace.sm,
                      AppSpace.lg,
                      14,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            QaadaPressable(
                              haptic: true,
                              child: IconButton(
                                tooltip: 'رجوع',
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                constraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                icon: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.jasmine
                                        .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.jasmine
                                          .withValues(alpha: 0.22),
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
                                    'شنوة نلعبو؟',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.appBar.copyWith(
                                      color: AppColors.jasmine,
                                      fontSize: 28,
                                      height: 1.15,
                                    ),
                                  ),
                                  Text(
                                    'اختار الصنف واللعبة',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.label.copyWith(
                                      color: AppColors.jasmine
                                          .withValues(alpha: 0.72),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            QaadaPressable(
                              haptic: true,
                              child: IconButton(
                                tooltip:
                                    _favoritesOnly ? 'ورّيني الكل' : 'المفضلة',
                                onPressed: () => setState(
                                  () => _favoritesOnly = !_favoritesOnly,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                icon: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: _favoritesOnly
                                        ? AppColors.accentGold
                                        : AppColors.jasmine
                                            .withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _favoritesOnly
                                          ? AppColors.accentGold
                                          : AppColors.jasmine
                                              .withValues(alpha: 0.22),
                                    ),
                                  ),
                                  child: Icon(
                                    _favoritesOnly
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    size: 19,
                                    color: _favoritesOnly
                                        ? AppColors.primaryDeep
                                        : AppColors.jasmine,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpace.xs),
                            const QaadaChechiaCompanion(
                              size: 44,
                              phrases: [
                                'شنوة نلعبو؟',
                                'اختار صنف!',
                                'اللمّة تستنى!',
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        QaadaCategoryTabs(
                          tabs: [
                            for (final category in hubCategories)
                              QaadaCategoryTab(
                                title: category.title,
                                icon: category.icon,
                                color: category.color,
                              ),
                          ],
                          selected: _page,
                          onSelected: (index) {
                            setState(() => _page = index);
                            _controller.animateToPage(
                              index,
                              duration: context.motionDuration(
                                const Duration(milliseconds: 300),
                              ),
                              curve: Curves.easeOutQuint,
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        _OnlineBanner(
                          onTap: () => _openOnlinePicker(context),
                        ),
                        const SizedBox(height: 8),
                        const _HubToolsRow(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedBackground(
              gradient: AppGradients.surface,
              patternOpacity: 0.20,
              child: Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: hubCategories.length,
                      onPageChanged: (index) => setState(() => _page = index),
                      itemBuilder: (context, index) {
                        final category = hubCategories[index];
                        return AnimatedBuilder(
                          animation: _controller,
                          builder: (context, child) {
                            final page = _controller.hasClients
                                ? (_controller.page ?? _page.toDouble())
                                : _page.toDouble();
                            final delta = (page - index).clamp(-1.0, 1.0);
                            final reduce = qaadaReduceMotion(context);
                            return Opacity(
                              opacity: reduce ? 1 : 1 - delta.abs() * 0.22,
                              child: Transform.translate(
                                offset: Offset(reduce ? 0 : delta * 26, 0),
                                child: Transform.scale(
                                  scale: reduce ? 1 : 1 - delta.abs() * 0.035,
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: _CategoryList(
                            category: category,
                            favorites: GameFavorites.notifier.value,
                            showFavoritesOnly: _favoritesOnly,
                            onRandom: () => _openRandom(index),
                            onGame: (game) => _openCategory(index, game),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpace.xs),
                  _Dots(
                    count: hubCategories.length,
                    active: _page,
                    onTap: (index) => _controller.animateToPage(
                      index,
                      duration: context.motionDuration(
                        const Duration(milliseconds: 300),
                      ),
                      curve: Curves.easeOutQuint,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شكون نلعبو أونلاين؟ اختيار اللعبة قبل ما ندخلو للغرفة.
Future<void> _openOnlinePicker(BuildContext context) async {
  final loup = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: AppColors.surfaceRaised,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'شكون نلعبو أونلاين؟',
              textAlign: TextAlign.center,
              style: AppType.sectionTitle.copyWith(color: AppColors.onSurface),
            ),
            const SizedBox(height: AppSpace.md),
            _onlinePickTile(
              context: sheetContext,
              title: 'ذيب في الحومة — أونلاين',
              subtitle: '6–24 لاعب: الذياب، الشوّافة، الحكيمة، والبقية.',
              icon: Icons.nights_stay_rounded,
              color: AppColors.danger,
              onTap: () => Navigator.pop(sheetContext, true),
            ),
            const SizedBox(height: AppSpace.sm),
            _onlinePickTile(
              context: sheetContext,
              title: 'شكون ما يعرفش؟ — أونلاين',
              subtitle: 'الكل يعرف الكلمة إلا واحد؛ اشرح وخمّن.',
              icon: Icons.theater_comedy_rounded,
              color: AppColors.primary,
              onTap: () => Navigator.pop(sheetContext, false),
            ),
          ],
        ),
      ),
    ),
  );
  if (loup == null || !context.mounted) return;
  Navigator.of(context).push(
    QaadaPageRoute<void>(
      builder: (_) =>
          loup ? const LoupOnlineScreen() : const OnlineGameScreen(),
    ),
  );
}

Widget _onlinePickTile({
  required BuildContext context,
  required String title,
  required String subtitle,
  required IconData icon,
  required Color color,
  required VoidCallback onTap,
}) {
  final radius = BorderRadius.circular(AppRadius.md);
  return Material(
    color: AppColors.surface,
    borderRadius: radius,
    child: InkWell(
      borderRadius: radius,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.md,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppType.label.copyWith(
                      color: AppColors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppType.bodySmall.copyWith(
                      color: AppColors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              directionalForwardIcon(Directionality.of(context)),
              color: AppColors.onSurfaceMuted,
              size: 18,
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
      ),
    ),
  );
}

/// صفّ اختصارات أدوات القعدة فوق بنر الأونلاين.
class _HubToolsRow extends StatelessWidget {
  const _HubToolsRow();

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, Widget)>[
      (Icons.today_rounded, 'تحدي اليوم', const DailyChallengeScreen()),
      (Icons.emoji_events_rounded, 'الإنجازات', const AchievementsScreen()),
      (Icons.history_rounded, 'السجل', const RoundHistoryScreen()),
      (Icons.print_rounded, 'كروت للطباعة', const PrintCardsScreen()),
    ];
    return SizedBox(
      height: 36,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              if (index > 0) const SizedBox(width: 6),
              Builder(
                builder: (context) {
                  final item = items[index];
                  return QaadaPressable(
                    haptic: true,
                    child: Material(
                      color: AppColors.jasmine.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => Navigator.of(context).push(
                          QaadaPageRoute<void>(builder: (_) => item.$3),
                        ),
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 11,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color:
                                  AppColors.jasmine.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.$1,
                                size: 15,
                                color: AppColors.accentGold,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                item.$2,
                                style: AppType.label.copyWith(
                                  color: AppColors.jasmine,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// شارات آخر نتيجة/أفضل نتيجة/عدد اللعب للعبة.
class _GameStatsBadges extends StatelessWidget {
  const _GameStatsBadges({
    required this.record,
    required this.accent,
    this.showPlayed = false,
  });

  final GameRecord record;
  final Color accent;
  final bool showPlayed;

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: AppType.label.copyWith(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        _chip(Icons.history_rounded, 'آخر نتيجة ${record.last}', accent),
        _chip(
          Icons.emoji_events_rounded,
          'الأفضل ${record.best}',
          AppColors.goldDeep,
        ),
        if (showPlayed)
          _chip(
            Icons.sports_esports_rounded,
            'لعبت ${record.played}',
            AppColors.onSurfaceMuted,
          ),
      ],
    );
  }
}

class _OnlineBanner extends StatelessWidget {
  const _OnlineBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(16));
    return QaadaPressable(
      haptic: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: AppGradients.gold,
          boxShadow: [
            BoxShadow(
              color: AppColors.accentGold.withValues(alpha: 0.30),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: AppColors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 9,
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.primaryDeep.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.wifi_rounded,
                      color: AppColors.primaryDeep,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'العبو أونلاين مع صحابكم',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppType.label.copyWith(
                        color: AppColors.onAccentGold,
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: AppColors.primaryDeep.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      directionalForwardIcon(Directionality.of(context)),
                      color: AppColors.primaryDeep,
                      size: 15,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// قائمة ألعاب الصنف: بطاقات كبيرة مقروءة، تتمّرر، بلا تصغير نص.
class _CategoryList extends StatelessWidget {
  const _CategoryList({
    required this.category,
    required this.favorites,
    required this.showFavoritesOnly,
    required this.onRandom,
    required this.onGame,
  });
  final HubCategory category;
  final Set<String> favorites;
  final bool showFavoritesOnly;
  final VoidCallback onRandom;
  final ValueChanged<int> onGame;

  @override
  Widget build(BuildContext context) {
    final indexed = <(int, HubGame)>[
      for (var i = 0; i < category.games.length; i++)
        if (!showFavoritesOnly || favorites.contains(category.games[i].title))
          (i, category.games[i]),
    ];
    return ListView.builder(
      padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpace.lg, AppSpace.md, AppSpace.lg, AppSpace.lg),
      itemCount: indexed.isEmpty ? 2 : indexed.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.md),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      category.color,
                      category.color.withValues(alpha: 0.78),
                    ],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: category.color.withValues(alpha: 0.26),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  category.icon,
                  color: AppColors.onPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.headline.copyWith(
                          color: AppColors.primaryDeep,
                          fontSize: 23,
                          height: 1.2,
                        )),
                    Text(category.note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.label.copyWith(
                          color: AppColors.onSurfaceMuted,
                          fontSize: 12,
                        )),
                  ],
                ),
              ),
              QaadaPressable(
                haptic: true,
                child: IconButton(
                  tooltip: 'فاجئني',
                  onPressed: onRandom,
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  icon: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: category.color.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: category.color.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Icon(
                      Icons.casino_rounded,
                      color: category.color,
                      size: 19,
                    ),
                  ),
                ),
              ),
            ]),
          );
        }
        if (indexed.isEmpty) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: category.color.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.favorite_border_rounded,
                    color: category.color,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'ما فماش ألعاب في المفضلة هنا',
                  textAlign: TextAlign.center,
                  style: AppType.title.copyWith(
                    color: AppColors.primaryDeep,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'نجّم أي لعبة من صفحتها باش تلقاها هنا.',
                  textAlign: TextAlign.center,
                  style: AppType.bodySmall.copyWith(
                    color: AppColors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          );
        }
        final (gameIndex, game) = indexed[i - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _GameCard(
            game: game,
            index: i - 1,
            accent: category.color,
            isFavorite: favorites.contains(game.title),
            onTap: () => onGame(gameIndex),
          ),
        );
      },
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.accent,
    required this.onTap,
    this.isFavorite = false,
    this.index = 0,
  });
  final HubGame game;
  final Color accent;
  final VoidCallback onTap;
  final bool isFavorite;
  final int index;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, GameRecord>>(
      valueListenable: GameStats.notifier,
      builder: (context, records, _) =>
          _buildCard(context, records[game.title]),
    );
  }

  Widget _buildCard(BuildContext context, GameRecord? record) {
    final radius = BorderRadius.circular(20);
    return QaadaEntrance(
      index: index,
      offset: const Offset(0, 10),
      child: QaadaPressable(
        haptic: true,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: radius,
            border: Border.all(color: AppColors.outline),
            boxShadow: AppElevation.level2,
          ),
          child: Material(
            color: AppColors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 12, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Hero(
                      tag: 'game-icon-${game.title}',
                      child: Material(
                        color: AppColors.transparent,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                accent.withValues(alpha: 0.16),
                                accent.withValues(alpha: 0.06),
                              ],
                              begin: AlignmentDirectional.topStart,
                              end: AlignmentDirectional.bottomEnd,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Icon(game.icon, color: accent, size: 26),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Flexible(
                              child: Text(game.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppType.title.copyWith(
                                      color: AppColors.primaryDeep,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      height: 1.25)),
                            ),
                            if (game.featured) ...[
                              const SizedBox(width: 4),
                              Tooltip(
                                message: 'نجم القعدة',
                                child: const Icon(Icons.star_rounded,
                                    size: 16, color: AppColors.accentGold),
                              ),
                            ],
                            if (isFavorite) ...[
                              const SizedBox(width: 4),
                              Tooltip(
                                message: 'في المفضلة',
                                child: const Icon(Icons.favorite_rounded,
                                    size: 15, color: AppColors.danger),
                              ),
                            ],
                          ]),
                          const SizedBox(height: 3),
                          Text(game.subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.bodySmall.copyWith(
                                  color: AppColors.onSurfaceMuted,
                                  fontSize: 12.5,
                                  height: 1.35)),
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 5,
                            runSpacing: 4,
                            children: [
                              for (final st in game.stats)
                                Container(
                                  padding:
                                      const EdgeInsetsDirectional.symmetric(
                                          horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSunken
                                        .withValues(alpha: 0.78),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text('${st.$1} ${st.$2}',
                                      style: AppType.label.copyWith(
                                          color: AppColors.onSurfaceMuted,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700)),
                                ),
                            ],
                          ),
                          if (record != null && record.played > 0) ...[
                            const SizedBox(height: 5),
                            _GameStatsBadges(record: record, accent: accent),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        directionalForwardIcon(Directionality.of(context)),
                        color: AppColors.onPrimary,
                        size: 16,
                        textDirection: TextDirection.ltr,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// بطاقة تفاصيل اللعبة: مثال، أرقام حقيقية، وزرّ البدء.
class GameDetailScreen extends StatefulWidget {
  const GameDetailScreen({
    super.key,
    required this.category,
    this.initialIndex = 0,
  });

  final HubCategory category;
  final int initialIndex;

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends State<GameDetailScreen> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);
  late int _page = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    GameFavorites.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _start(HubGame game) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(builder: (_) => game.build()),
    );
  }

  void _openRules(HubGame game) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(
        builder: (_) => GameRulesScreen(initialGameTitle: game.title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final back = directionalBackIcon(Directionality.of(context));
    final forward = directionalForwardIcon(Directionality.of(context));
    return Scaffold(
      backgroundColor: AppColors.primaryDeep,
      body: AnimatedBackground(
        gradient: AppGradients.night,
        patternOpacity: 0.24,
        child: SafeArea(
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.appBar.copyWith(
                              color: AppColors.jasmine,
                              fontSize: 26,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            category.note,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.label.copyWith(
                              color: AppColors.jasmine.withValues(alpha: 0.68),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ValueListenableBuilder<Set<String>>(
                      valueListenable: GameFavorites.notifier,
                      builder: (context, favorites, _) {
                        final game =
                            category.games[_page % category.games.length];
                        final fav = favorites.contains(game.title);
                        return QaadaPressable(
                          haptic: true,
                          child: IconButton(
                            tooltip: fav ? 'حيّد من المفضلة' : 'زيد للمفضلة',
                            onPressed: () => GameFavorites.toggle(game.title),
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            icon: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: fav
                                    ? AppColors.accentGold
                                    : AppColors.jasmine.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: fav
                                      ? AppColors.accentGold
                                      : AppColors.jasmine
                                          .withValues(alpha: 0.22),
                                ),
                              ),
                              child: Icon(
                                fav
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 19,
                                color: fav
                                    ? AppColors.primaryDeep
                                    : AppColors.jasmine,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: AppSpace.xs),
                    const QaadaChechiaCompanion(
                      size: 42,
                      mood: QaadaChechiaCompanionMood.thinking,
                      phrases: ['هذي تعجبك!', 'اسحب وشوف!', 'يلا نبداو؟'],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: category.games.length,
                  onPageChanged: (index) => setState(() => _page = index),
                  itemBuilder: (context, index) {
                    final game = category.games[index];
                    return AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        final page = _controller.hasClients
                            ? (_controller.page ?? _page.toDouble())
                            : _page.toDouble();
                        final delta = (page - index).clamp(-1.0, 1.0);
                        final reduce = qaadaReduceMotion(context);
                        return Opacity(
                          opacity: reduce ? 1 : 1 - delta.abs() * 0.25,
                          child: Transform.translate(
                            offset: Offset(reduce ? 0 : delta * 30, 0),
                            child: Transform.scale(
                              scale: reduce ? 1 : 1 - delta.abs() * 0.04,
                              child: Transform.rotate(
                                angle: reduce ? 0 : delta * 0.012,
                                child: child,
                              ),
                            ),
                          ),
                        );
                      },
                      child: LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            AppSpace.lg,
                            AppSpace.sm,
                            AppSpace.lg,
                            AppSpace.sm,
                          ),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight:
                                  (box.maxHeight - 16).clamp(0.0, 9999.0),
                            ),
                            child: Center(
                              child: _DetailCard(
                                game: game,
                                color: category.color,
                                forward: forward,
                                onStart: () => _start(game),
                                onRules: () => _openRules(game),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              _Dots(
                count: category.games.length,
                active: _page,
                activeColor: AppColors.accentGold,
                inactiveColor: AppColors.jasmine.withValues(alpha: 0.28),
                onTap: (index) => _controller.animateToPage(
                  index,
                  duration: context.motionDuration(
                    const Duration(milliseconds: 300),
                  ),
                  curve: Curves.easeOutQuint,
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: AppSpace.lg,
                  top: AppSpace.xs,
                ),
                child: Text(
                  'اسحب يمين ويسار',
                  style: AppType.label.copyWith(
                    color: AppColors.jasmine.withValues(alpha: 0.62),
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

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.game,
    required this.color,
    required this.forward,
    required this.onStart,
    required this.onRules,
  });

  final HubGame game;
  final Color color;
  final IconData forward;
  final VoidCallback onStart;
  final VoidCallback onRules;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final compact = screenH < 760;
    final tiny = screenH < 620;
    final heroPad = tiny ? 12.0 : (compact ? 14.0 : 18.0);
    final radius = BorderRadius.circular(28);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppElevation.level3,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(16, heroPad, 16, heroPad + 2),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, AppColors.primaryDeep],
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                  ),
                ),
                child: Stack(
                  children: [
                    PositionedDirectional(
                      start: 12,
                      top: 12,
                      child: Hero(
                        tag: 'game-icon-${game.title}',
                        child: Material(
                          color: AppColors.transparent,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.jasmine,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.jasmine.withValues(alpha: 0.5),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryDeep
                                      .withValues(alpha: 0.25),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(game.icon, color: color, size: 24),
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      end: -26,
                      top: -22,
                      child: Icon(
                        game.icon,
                        size: 150,
                        color: AppColors.jasmine.withValues(alpha: 0.09),
                      ),
                    ),
                    PositionedDirectional(
                      start: -14,
                      bottom: -34,
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 96,
                        color: AppColors.jasmine.withValues(alpha: 0.07),
                      ),
                    ),
                    Column(
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.jasmine.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColors.jasmine.withValues(alpha: 0.26),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                game.icon,
                                color: AppColors.jasmine,
                                size: 13,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'لعبة من القعدة',
                                style: AppType.label.copyWith(
                                  color: AppColors.jasmine,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: tiny ? 4 : 6),
                        QaadaChechiaCompanion(
                          size: tiny ? 42 : (compact ? 52 : 64),
                          mood: QaadaChechiaCompanionMood.cheer,
                          phrases: [
                            'يلا نلعبوها!',
                            'هذي ممتعة!',
                            'حضّر اللمّة!',
                          ],
                        ),
                        SizedBox(height: tiny ? 2 : 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            game.title,
                            style: AppType.headline.copyWith(
                              color: AppColors.jasmine,
                              fontSize: compact ? 28 : 34,
                              shadows: [
                                Shadow(
                                  color: AppColors.primaryDeep
                                      .withValues(alpha: 0.45),
                                  blurRadius: 12,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          game.subtitle,
                          textAlign: TextAlign.center,
                          maxLines: compact ? 2 : 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.bodySmall.copyWith(
                            color: AppColors.jasmine.withValues(alpha: 0.88),
                            fontSize: 13.2,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                color: AppColors.surfaceRaised,
                padding: EdgeInsetsDirectional.fromSTEB(
                  16,
                  compact ? 12 : 16,
                  16,
                  compact ? 14 : 16,
                ),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(compact ? 11 : 14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSunken,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: color.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.format_quote_rounded,
                              color: color,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'مثال',
                                  style: AppType.label.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  game.example,
                                  maxLines: compact ? 2 : 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppType.bodySmall.copyWith(
                                    color: AppColors.onSurface,
                                    fontSize: 13.2,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: compact ? 10 : 14),
                    Row(
                      children: [
                        for (var i = 0; i < game.stats.length; i++) ...[
                          if (i > 0)
                            Container(
                              width: 1,
                              height: compact ? 24 : 28,
                              color: AppColors.outline,
                            ),
                          Expanded(
                            child: QaadaEntrance(
                              index: i,
                              offset: const Offset(0, 6),
                              child: Column(
                                children: [
                                  Text(
                                    game.stats[i].$1,
                                    textDirection: TextDirection.ltr,
                                    maxLines: 1,
                                    style: AppType.title.copyWith(
                                      color: AppColors.primaryDeep,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 18,
                                    ),
                                  ),
                                  Text(
                                    game.stats[i].$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppType.label.copyWith(
                                      color: AppColors.onSurfaceMuted,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    ValueListenableBuilder<Map<String, GameRecord>>(
                      valueListenable: GameStats.notifier,
                      builder: (context, records, _) {
                        final record = records[game.title];
                        if (record == null || record.played == 0) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSunken,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: color.withValues(alpha: 0.14),
                              ),
                            ),
                            child: _GameStatsBadges(
                              record: record,
                              accent: color,
                              showPlayed: true,
                            ),
                          ),
                        );
                      },
                    ),
                    Align(
                      child: TextButton.icon(
                        onPressed: onRules,
                        icon: const Icon(Icons.menu_book_rounded, size: 17),
                        label: Text('قواعد «${game.title}»'),
                        style: TextButton.styleFrom(
                          foregroundColor: color,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          textStyle: AppType.label.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: compact ? 6 : 10),
                    BigButton(
                      label: 'ابدا «${game.title}»',
                      color: color,
                      foreground: _onColor(color),
                      height: compact ? 52 : 56,
                      icon: forward,
                      iconTextDirection: TextDirection.ltr,
                      iconPosition: IconPosition.end,
                      onPressed: onStart,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({
    required this.count,
    required this.active,
    this.onTap,
    this.activeColor = AppColors.primaryDeep,
    this.inactiveColor,
  });

  final int count;
  final int active;
  final ValueChanged<int>? onTap;
  final Color activeColor;
  final Color? inactiveColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Semantics(
            button: onTap != null,
            selected: i == active,
            label: 'الصفحة ${i + 1}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap == null ? null : () => onTap!(i),
              child: SizedBox(
                width: 28,
                height: 28,
                child: Center(
                  child: AnimatedContainer(
                    duration: context.motionDuration(AppMotion.short),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == active ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == active
                          ? activeColor
                          : (inactiveColor ??
                              AppColors.primary.withValues(alpha: 0.24)),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
