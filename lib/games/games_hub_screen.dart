import 'package:flutter/material.dart';

import '../data/cards.dart';
import '../data/packs.dart';
import '../data/party_content.dart';
import '../data/quiz_content.dart';
import '../models.dart';
import '../online/online_game_screen.dart';
import '../screens/setup_screen.dart';
import '../theme.dart';
import '../widgets/animated_background.dart';
import '../utils/animations.dart';
import '../widgets/arch_frame.dart';
import '../widgets/fun_motion.dart';
import 'card_deck_screen.dart';
import 'connections_screen.dart';
import 'count_replace_screen.dart';
import 'daily_question_screen.dart';
import 'five_things_screen.dart';
import 'game_ui.dart';
import 'impostor_screen.dart';
import 'last_letter_screen.dart';
import 'name_animal_screen.dart';
import 'quiz_screen.dart';
import 'reflex_screen.dart';
import 'truth_dare_screen.dart';
import 'word_bomb_screen.dart';
import 'who_am_i_screen.dart';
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
  });

  final String title;
  final String subtitle;
  final String example;
  final IconData icon;
  final List<(String, String)> stats;
  final Widget Function() build;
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

/// محتوى الهب. الأرقام تتقرا من الداتا، موش مكتوبة بليد.
final List<HubCategory> hubCategories = [
  HubCategory(
    title: 'اشرح وخمّن',
    note: 'انت تشرح وصحابك يخمّنو.',
    icon: Icons.record_voice_over_rounded,
    color: AppColors.primary,
    games: [
      HubGame(
        title: 'ما تقولهاش',
        subtitle: 'اشرح الكلمة من غير الكلمات الممنوعة.',
        example: '«كسكسي» — ممنوع: سميد، كسكاس، لحم.',
        icon: Icons.record_voice_over_rounded,
        stats: [
          ('${basicPack.taboo.length}', 'كارت'),
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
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
        stats: [
          ('${basicPack.charades.length}', 'موقف'),
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
        ],
        build: () => SetupScreen(
          initialPackIds: [basicPack.id],
          initialMode: ChallengeMode.charades,
          title: 'مثّل',
        ),
      ),
      HubGame(
        title: 'كمّل المثل',
        subtitle: 'قول بداية المثل، والفريق يكمّل.',
        example: '«اللي فات… مات.»',
        icon: Icons.format_quote_rounded,
        stats: [
          ('${proverbsPack.taboo.length}', 'مثل'),
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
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
          ('${songsPack.taboo.length}', 'أغنية'),
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
        ],
        build: () => SetupScreen(
          initialPackIds: [songsPack.id],
          initialMode: ChallengeMode.taboo,
          title: 'دندن الأغنية',
        ),
      ),
      HubGame(
        title: 'على جبينك',
        subtitle: 'الكلمة على جبينك، والفريق يوصفها من غير ما يقولها.',
        example: '«طبيب» — الفريق يوصف وإنت تخمّن.',
        icon: Icons.face_rounded,
        stats: [
          ('${foreheadPack.taboo.length}', 'كلمة'),
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
        ],
        build: () => SetupScreen(
          initialPackIds: [foreheadPack.id],
          initialMode: ChallengeMode.taboo,
          title: 'على جبينك',
        ),
      ),
      HubGame(
        title: 'خمّن من الوصف',
        subtitle: 'وصّف الكلمة من غير الكلمات الممنوعة.',
        example: '«سوسة» — ممنوع: ساحل، رباط، سياحة.',
        icon: Icons.description_rounded,
        stats: [
          ('${describePack.taboo.length}', 'كارت'),
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
        ],
        build: () => SetupScreen(
          initialPackIds: [describePack.id],
          initialMode: ChallengeMode.taboo,
          title: 'خمّن من الوصف',
        ),
      ),
      HubGame(
        title: 'شنوة معناها؟',
        subtitle: 'فسّر معنى الكلمة بالدارجة التونسية.',
        example: '«برشا» — معناها كثير.',
        icon: Icons.translate_rounded,
        stats: [
          ('${dialectPack.taboo.length}', 'كلمة'),
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
        ],
        build: () => SetupScreen(
          initialPackIds: [dialectPack.id],
          initialMode: ChallengeMode.taboo,
          title: 'شنوة معناها؟',
        ),
      ),
      HubGame(
        title: 'باك رمضان',
        subtitle: 'ما تقولهاش ومثّل في أجواء رمضان.',
        example: '«السحور» ولا مثّل بوطبيلة يفيّق الحومة.',
        icon: Icons.nightlight_round,
        stats: [
          ('${ramadanPack.taboo.length + ramadanPack.charades.length}', 'كارت'),
          ('45–90', 'ثانية'),
          ('2–4', 'فرق'),
        ],
        build: () => SetupScreen(
          initialPackIds: [ramadanPack.id],
          initialMode: ChallengeMode.mixed,
          title: 'باك رمضان',
        ),
      ),
      HubGame(
        title: 'شكون أنا؟',
        subtitle: 'خمّن الهوية بأسئلة جوابها نعم أو لا.',
        example: 'هل أنا حيوان؟ هل نعيش في البحر؟',
        icon: Icons.person_search_rounded,
        stats: [
          ('${expandedWhoAmI.length}', 'هوية'),
          ('نعم/لا', 'أسئلة'),
          ('2+', 'لاعبين'),
        ],
        build: () => const WhoAmIScreen(),
      ),
    ],
  ),
  HubCategory(
    title: 'قعدة الصحاب',
    note: 'ألعاب تضحّك الجماعة.',
    icon: Icons.celebration_rounded,
    color: AppColors.danger,
    games: [
      HubGame(
        title: 'برّا السالفة',
        subtitle: 'واحد ما يعرفش الكلمة، والجماعة تكشفو بالأسئلة.',
        example: 'الكلمة «بحر» — شكون ما يعرفهاش وهو يتصنّع؟',
        icon: Icons.visibility_off_rounded,
        stats: [
          ('${impostorWords.length}', 'كلمة'),
          ('5', 'دقايق'),
          ('3–8', 'لاعبين'),
        ],
        build: () => const ImpostorScreen(),
      ),
      HubGame(
        title: 'خمسة حوايج',
        subtitle: 'سمّي خمسة في الوقت اللي عندك.',
        example: '«خمسة ألوان» — بسرعة، الوقت يعدّي.',
        icon: Icons.filter_5_rounded,
        stats: [
          ('${fiveThings.length}', 'موضوع'),
          ('60', 'ثانية'),
          ('2–8', 'لاعبين'),
        ],
        build: () => const FiveThingsScreen(),
      ),
      HubGame(
        title: 'بومبة الكلمة',
        subtitle: 'قول كلمة فيها المقطع قبل ما تنفجر.',
        example: '«بر» — بريك، بحر، برشا.',
        icon: Icons.timer_rounded,
        stats: [
          ('${bombSyllables.length}', 'مقطع'),
          ('60', 'ثانية'),
          ('2–8', 'لاعبين'),
        ],
        build: () => const WordBombScreen(),
      ),
      HubGame(
        title: 'حقيقة ولا تحدّي — صحاب',
        subtitle: 'كارت يقلب بين سؤال وتحدّي.',
        example: '«آخر كذبة قلتها؟» ولا تحدّي يختارو الفريق.',
        icon: Icons.favorite_rounded,
        stats: [
          ('${truthFriends.length + dareFriends.length}', 'سؤال/تحدّي'),
          ('2–8', 'لاعبين'),
          ('بلا وقت', 'جولات'),
        ],
        build: () => const TruthDareScreen(friends: true),
      ),
      HubGame(
        title: 'حقيقة ولا تحدّي — عايلة',
        subtitle: 'نسخة خفيفة ومناسبة للعايلة الكل.',
        example: 'حقيقة من الذكريات ولا تحدّي يضحّك الدار.',
        icon: Icons.family_restroom_rounded,
        stats: [
          ('${truthFamily.length + dareFamily.length}', 'سؤال/تحدّي'),
          ('2–8', 'لاعبين'),
          ('بلا وقت', 'جولات'),
        ],
        build: () => const TruthDareScreen(friends: false),
      ),
      HubGame(
        title: 'ما تضحكش',
        subtitle: 'اقرا ولا مثّل التحدّي وحافظ على وجهك جدّي.',
        example: 'قول جملة غريبة بصوت مذيع أخبار من غير ما تضحك.',
        icon: Icons.sentiment_neutral_rounded,
        stats: [
          ('${laughLines.length}', 'تحدّي'),
          ('30', 'ثانية'),
          ('2+', 'لاعبين'),
        ],
        build: () => CardDeckScreen(
          title: 'ما تضحكش',
          instruction: 'نفّذ الكارت وحاول ما تضحكش حتى يخلص الوقت.',
          items: laughLines,
          seconds: 30,
        ),
      ),
      HubGame(
        title: 'شكون الأكثر احتمالاً؟',
        subtitle: 'صوّتو على صاحبكم اللي ينطبق عليه السؤال أكثر.',
        example: 'شكون أكثر واحد ينسى مفاتيحه؟',
        icon: Icons.how_to_vote_rounded,
        stats: [
          ('${mostLikely.length}', 'سؤال'),
          ('تصويت', 'اللعب'),
          ('3+', 'لاعبين'),
        ],
        build: () => CardDeckScreen(
          title: 'شكون الأكثر احتمالاً؟',
          instruction: 'اقراو السؤال وصوّتو في نفس الوقت على واحد منكم.',
          items: mostLikely,
        ),
      ),
      HubGame(
        title: 'عمري ما',
        subtitle: 'اللي عمل الحاجة يعترف ويخسر نقطة ولا يشرب ماء.',
        example: 'عمري ما فوّتت اللواج.',
        icon: Icons.back_hand_rounded,
        stats: [
          ('${neverHaveI.length}', 'جملة'),
          ('اعتراف', 'اللعب'),
          ('3+', 'لاعبين'),
        ],
        build: () => CardDeckScreen(
          title: 'عمري ما',
          instruction: 'اللي عمل الحاجة اللي في الكارت يعترف قدّام الجماعة.',
          items: neverHaveI,
        ),
      ),
    ],
  ),
  HubCategory(
    title: 'أسئلة وتحدّي',
    note: 'ثقافة، ذكاء، وتحدّي.',
    icon: Icons.quiz_rounded,
    color: AppColors.success,
    games: [
      HubGame(
        title: 'تريفيا عامة',
        subtitle: 'تونس والعالم: جغرافيا، علوم، ثقافة ورياضة.',
        example: 'شكون أسّست قرطاج؟ عليسة.',
        icon: Icons.quiz_rounded,
        stats: [
          ('${triviaQuestions.length}', 'سؤال'),
          ('20', 'ثانية'),
          ('2–6', 'لاعبين'),
        ],
        build: () => QuizScreen(
          title: 'تريفيا عامة',
          questions: triviaQuestions,
        ),
      ),
      HubGame(
        title: 'صحّ ولا غلط',
        subtitle: 'اقرا الجملة وقول صحّ ولا غلط.',
        example: '«تونس فيها 24 ولاية» — صحّ.',
        icon: Icons.fact_check_rounded,
        stats: [
          ('${trueFalseQuestions.length}', 'جملة'),
          ('15', 'ثانية'),
          ('2–6', 'لاعبين'),
        ],
        build: () => QuizScreen(
          title: 'صحّ ولا غلط',
          questions: [
            for (final (text, answer) in trueFalseQuestions)
              TriviaQuestion(text, const ['صحّ', 'غلط'], answer ? 0 : 1),
          ],
        ),
      ),
      HubGame(
        title: 'جمّع الكلمات',
        subtitle: 'أربع مجموعات، وكل مجموعة فيها أربع كلمات.',
        example: 'كلمات البحر، كلمات المطبخ، كلمات العرس.',
        icon: Icons.grid_view_rounded,
        stats: [
          ('${wordPuzzles.length}', 'لغز'),
          ('5', 'دقايق'),
          ('1+', 'لاعبين'),
        ],
        build: () => const ConnectionsScreen(),
      ),
      HubGame(
        title: 'تحدّي الدقيقة',
        subtitle: 'ستّين ثانية، وكارت جديد كل مرّة.',
        example: '«سمّي 5 فواكه» — عندك دقيقة.',
        icon: Icons.hourglass_bottom_rounded,
        stats: [
          ('${minuteDares.length}', 'تحدّي'),
          ('60', 'ثانية'),
          ('2–8', 'لاعبين'),
        ],
        build: () => const CardDeckScreenForHub(),
      ),
      HubGame(
        title: 'إنسان حيوان نبات بلاد',
        subtitle: 'حرف واحد وفئات، والسرعة تحكم.',
        example: 'حرف الباء: إنسان، حيوان، نبات، بلاد وفئة زايدة.',
        icon: Icons.abc_rounded,
        stats: [
          ('${nameAnimalPrompts.length}', 'تحدّي'),
          ('60', 'ثانية'),
          ('2+', 'لاعبين'),
        ],
        build: () => const NameAnimalPlantScreen(),
      ),
      HubGame(
        title: 'الحرف الأخير',
        subtitle: 'كل كلمة تبدأ بآخر حرف من الكلمة اللي قبلها.',
        example: 'كسكسي ← ياسمين ← نابل…',
        icon: Icons.link_rounded,
        stats: [
          ('${lastLetterWords.length}', 'كلمة'),
          ('سلسلة', 'اللعب'),
          ('2–6', 'لاعبين'),
        ],
        build: () => const LastLetterScreen(),
      ),
    ],
  ),
  HubCategory(
    title: 'كل نهار',
    note: 'حاجة جديدة كل نهار.',
    icon: Icons.today_rounded,
    color: AppColors.accentGold,
    games: [
      HubGame(
        title: 'كلمة اليوم',
        subtitle: 'كلمة جديدة كل نهار، ومحاولات محدودة.',
        example: 'كلمة من 5 حروف — عندك 6 محاولات.',
        icon: Icons.grid_on_rounded,
        stats: [
          ('${wordleWords.length}', 'كلمة'),
          ('6', 'محاولات'),
          ('1', 'لاعب'),
        ],
        build: () => const WordleScreen(),
      ),
      HubGame(
        title: 'سؤال اليوم',
        subtitle: 'سؤال جديد كل نهار، والجواب بعده.',
        example: 'جاوب، وشوف الشرح بعد.',
        icon: Icons.today_rounded,
        stats: [
          ('${dailyQuestionPool.length}', 'سؤال'),
          ('1', 'لاعب'),
          ('بلا وقت', 'جواب'),
        ],
        build: () => const DailyQuestionScreen(),
      ),
      HubGame(
        title: 'ردّ الفعل',
        subtitle: 'شوف اللون… واضغط بسرعة.',
        example: 'الضو يتبدّل، والسرعة تحكم.',
        icon: Icons.bolt_rounded,
        stats: [
          ('${reflexPrompts.length}', 'تحدّي'),
          ('2+', 'لاعبين'),
          ('سرعة', 'التحدّي'),
        ],
        build: () => const ReflexScreen(),
      ),
      HubGame(
        title: 'بدّل العدد',
        subtitle: 'جاوب بالعدد اللي يطلب منك.',
        example: '«بدّل 3 بـ 7» — بسرعة.',
        icon: Icons.swap_horiz_rounded,
        stats: [
          ('2–8', 'لاعبين'),
          ('60', 'ثانية'),
          ('${countReplacePrompts.length}', 'قاعدة'),
        ],
        build: () => const CountReplaceScreen(),
      ),
    ],
  ),
];

/// غلاف صغير باش نخليو الـconst في القائمة.
class CardDeckScreenForHub extends StatelessWidget {
  const CardDeckScreenForHub({super.key});

  @override
  Widget build(BuildContext context) {
    return CardDeckScreen(
      title: 'تحدّي الدقيقة',
      instruction: 'عندك 60 ثانية. كل كارت تحدّي جديد.',
      items: minuteDares,
      seconds: 60,
    );
  }
}

/// شنوة نلعبو؟ — كاروسيل أصناف، وكل لعبة تفتح بطاقتها.
class GamesHubScreen extends StatefulWidget {
  const GamesHubScreen({super.key});

  @override
  State<GamesHubScreen> createState() => _GamesHubScreenState();
}

class _GamesHubScreenState extends State<GamesHubScreen> {
  final PageController _controller = PageController(viewportFraction: 0.94);
  int _page = 0;

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    final back = directionalBackIcon(Directionality.of(context));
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
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'شنوة نلعبو؟',
                            style: AppType.appBar.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'اسحب واختار الصنف',
                            style: AppType.bodySmall.copyWith(
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const QaadaChechiaCompanion(
                      size: 48,
                      phrases: ['شنوة نلعبو؟', 'اختار صنف!', 'اللمّة تستنى!'],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              _CategoryTabs(
                selected: _page,
                onSelected: (index) {
                  setState(() => _page = index);
                  _controller.animateToPage(
                    index,
                    duration: context.motionDuration(AppMotion.cardSwap),
                    curve: AppMotion.cardSwapCurve,
                  );
                },
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpace.lg,
                  0,
                  AppSpace.lg,
                  AppSpace.xs,
                ),
                child: _OnlineBanner(
                  onTap: () => Navigator.of(context).push(
                    QaadaPageRoute<void>(
                      builder: (_) => const OnlineGameScreen(),
                    ),
                  ),
                ),
              ),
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
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.xs,
                          vertical: AppSpace.sm,
                        ),
                        child: _CategoryCard(
                          category: category,
                          onGame: (game) => _openCategory(index, game),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              _Dots(
                count: hubCategories.length,
                active: _page,
                onTap: (index) => _controller.animateToPage(
                  index,
                  duration: context.motionDuration(AppMotion.cardSwap),
                  curve: AppMotion.cardSwapCurve,
                ),
              ),
              const SizedBox(height: AppSpace.sm),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnlineBanner extends StatelessWidget {
  const _OnlineBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.pill);
    return QaadaPressable(
      haptic: true,
      child: QaadaShimmer(
        child: Material(
          color: AppColors.primaryDeep,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.md,
                vertical: AppSpace.sm,
              ),
              child: Row(
                children: [
                  const QaadaPulse(
                    maxScale: 1.12,
                    child: Icon(
                      Icons.wifi_rounded,
                      color: AppColors.accentGold,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  Expanded(
                    child: Text(
                      'العبو أونلاين مع صحابكم',
                      style: AppType.label.copyWith(
                        color: AppColors.onPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(
                    directionalForwardIcon(Directionality.of(context)),
                    color: AppColors.onPrimary,
                    size: 18,
                    textDirection: TextDirection.ltr,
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

class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
        itemCount: hubCategories.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpace.sm),
        itemBuilder: (context, index) {
          final category = hubCategories[index];
          final active = index == selected;
          return QaadaEntrance(
            index: index,
            offset: const Offset(0, 8),
            child: QaadaSelectionPop(
              selected: active,
              child: Material(
                color: active ? category.color : AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: () => onSelected(index),
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpace.md,
                      vertical: AppSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: active ? category.color : AppColors.outline,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          category.icon,
                          size: AppIconSize.sm,
                          color: active
                              ? _onColor(category.color)
                              : category.color,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Text(
                          category.title,
                          style: AppType.label.copyWith(
                            color: active
                                ? _onColor(category.color)
                                : AppColors.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.onGame});

  final HubCategory category;
  final ValueChanged<int> onGame;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: ArchFrame(
        frameColor: category.color,
        dotColor: category.color == AppColors.accentGold
            ? AppColors.primaryDeep
            : AppColors.accentGold,
        innerColor: category.color,
        watermark: false,
        band: 4,
        topFactor: 0.3,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 16),
        child: Column(
          children: [
            QaadaPulse(
              maxScale: 1.05,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  category.icon,
                  color: category.color,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                category.title,
                style: AppType.headline.copyWith(
                  color: _onColor(category.color),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              category.note,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppType.bodySmall.copyWith(
                color: _onColor(category.color).withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final rows = (category.games.length + 1) ~/ 2;
                  final tileHeight =
                      ((constraints.maxHeight - (rows - 1) * AppSpace.sm) /
                              rows)
                          .clamp(64.0, 185.0);
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var row = 0; row < rows; row++) ...[
                        if (row > 0) const SizedBox(height: AppSpace.sm),
                        SizedBox(
                          height: tileHeight,
                          child: Row(
                            children: [
                              for (var col = 0; col < 2; col++) ...[
                                if (col > 0) const SizedBox(width: AppSpace.sm),
                                Expanded(
                                  child: row * 2 + col < category.games.length
                                      ? _GameTile(
                                          game: category.games[row * 2 + col],
                                          color: category.color,
                                          index: row * 2 + col,
                                          onTap: () => onGame(row * 2 + col),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({
    required this.game,
    required this.color,
    required this.onTap,
    this.index = 0,
  });

  final HubGame game;
  final Color color;
  final VoidCallback onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    return QaadaEntrance(
      index: index,
      offset: const Offset(0, 12),
      beginRotation: index.isEven ? -0.01 : 0.01,
      child: QaadaPressable(
        haptic: true,
        child: Material(
          color: AppColors.cardFace,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpace.sm,
                vertical: AppSpace.xs,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  QaadaPulse(
                    maxScale: 1.08,
                    child: Icon(game.icon, color: color, size: 24),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      game.title,
                      maxLines: 1,
                      style: AppType.label.copyWith(
                        color: AppColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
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
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _start(HubGame game) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(builder: (_) => game.build()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final back = directionalBackIcon(Directionality.of(context));
    final forward = directionalForwardIcon(Directionality.of(context));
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.title,
                            style: AppType.appBar.copyWith(
                              color: category.color,
                            ),
                          ),
                          Text(
                            category.note,
                            style: AppType.bodySmall.copyWith(
                              color: AppColors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const QaadaChechiaCompanion(
                      size: 44,
                      mood: QaadaChechiaCompanionMood.thinking,
                      phrases: ['هذي تعجبك!', 'اسحب وشوف!', 'يلا نبداو؟'],
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpace.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: category.color,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        '${category.games.length} ألعاب',
                        style: AppType.label.copyWith(
                          color: _onColor(category.color),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.sm),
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
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppSpace.lg,
                          AppSpace.xs,
                          AppSpace.lg,
                          AppSpace.xs,
                        ),
                        child: _DetailCard(
                          game: game,
                          color: category.color,
                          forward: forward,
                          onStart: () => _start(game),
                        ),
                      ),
                    );
                  },
                ),
              ),
              _Dots(
                count: category.games.length,
                active: _page,
                onTap: (index) => _controller.animateToPage(
                  index,
                  duration: context.motionDuration(AppMotion.cardSwap),
                  curve: AppMotion.cardSwapCurve,
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: AppSpace.lg,
                  top: AppSpace.sm,
                ),
                child: Text(
                  'اسحب يمين ويسار',
                  style: AppType.label.copyWith(
                    color: AppColors.onSurfaceMuted,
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
  });

  final HubGame game;
  final Color color;
  final IconData forward;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: ArchFrame(
        frameColor: color,
        innerColor: AppColors.cardFace,
        watermark: true,
        band: 4,
        topFactor: 0.3,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 14),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                const QaadaChechiaCompanion(
                  size: 66,
                  mood: QaadaChechiaCompanionMood.cheer,
                  phrases: ['يلا نلعبوها!', 'هذي ممتعة!', 'حضّر اللمّة!'],
                ),
                PositionedDirectional(
                  end: -10,
                  bottom: 0,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColors.surfaceRaised, width: 2),
                    ),
                    child: Icon(game.icon, color: color, size: 20),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                game.title,
                style: AppType.headline.copyWith(color: color),
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              game.subtitle,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: AppType.bodySmall.copyWith(
                color: AppColors.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Expanded(
              child: Center(
                child: QaadaShimmer(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpace.sm),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مثال',
                          style: AppType.label.copyWith(
                            color: AppColors.danger,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          game.example,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.bodySmall.copyWith(
                            color: AppColors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: AppSpace.sm,
              ),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.outline, width: 1),
                ),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < game.stats.length; i++) ...[
                    if (i > 0)
                      Container(
                        width: 1,
                        height: 34,
                        color: AppColors.outline,
                      ),
                    Expanded(
                      child: QaadaEntrance(
                        index: i,
                        offset: const Offset(0, 8),
                        child: Column(
                          children: [
                            Text(
                              game.stats[i].$1,
                              textDirection: TextDirection.ltr,
                              maxLines: 1,
                              style: AppType.title.copyWith(
                                color: color,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              game.stats[i].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.label.copyWith(
                                color: AppColors.onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            BigButton(
              label: 'ابدا «${game.title}»',
              color: color,
              foreground: _onColor(color),
              icon: forward,
              iconTextDirection: TextDirection.ltr,
              iconPosition: IconPosition.end,
              onPressed: onStart,
            ),
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active, this.onTap});

  final int count;
  final int active;
  final ValueChanged<int>? onTap;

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
                          ? AppColors.primary
                          : AppColors.primary.withValues(alpha: 0.24),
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
