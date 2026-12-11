import 'package:flutter/material.dart';

import '../data/party_content.dart';
import '../data/quiz_content.dart';
import '../models.dart';
import '../screens/setup_screen.dart';
import '../theme.dart';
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

/// Game Hub Screen — categorized games with personality tiles.
class GamesHubScreen extends StatelessWidget {
  const GamesHubScreen({super.key});

  static final List<TriviaQuestion> _trueFalse = [
    for (final (question, answer) in trueFalseQuestions)
      TriviaQuestion(question, const ['صحّ', 'غلط'], answer ? 0 : 1),
  ];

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
        games: [
          GameEntry(
            title: 'ما تقولهاش ومثّل',
            subtitle: 'اللعبة الأصلية: باك الأساسي، رمضان، وخليط.',
            icon: Icons.block_rounded,
            accentColor: AppColors.primary,
            onTap: () => _openSetup(
              context,
              packs: null,
              title: 'ما تقولهاش ومثّل',
            ),
          ),
          GameEntry(
            title: 'خمّن اللي على جبينك',
            subtitle: 'التليفون على الجبين، والفريق يوصفلك.',
            icon: Icons.face_rounded,
            accentColor: AppColors.secondary,
            onTap: () => _openSetup(
              context,
              packs: const ['forehead'],
              title: 'خمّن اللي على جبينك',
            ),
          ),
          GameEntry(
            title: 'كمّل المثل',
            subtitle: 'نص المثل الشعبي، والفريق يكمّلو.',
            icon: Icons.format_quote_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _openSetup(
              context,
              packs: const ['proverbs'],
              title: 'كمّل المثل',
            ),
          ),
          GameEntry(
            title: 'دندن الأغنية',
            subtitle: 'دندن بلا كلمات، والفريق يخمّن العنوان.',
            icon: Icons.music_note_rounded,
            accentColor: AppColors.secondary,
            onTap: () => _openSetup(
              context,
              packs: const ['songs'],
              title: 'دندن الأغنية',
            ),
          ),
          GameEntry(
            title: 'قول 5 حاجات',
            subtitle: 'فئة و10 ثواني.',
            icon: Icons.timer_rounded,
            accentColor: AppColors.error,
            onTap: () => _push(context, const FiveThingsScreen()),
          ),
          GameEntry(
            title: 'خمّن من الوصف',
            subtitle: 'ولاية، أكلة ولا بلاصة.',
            icon: Icons.travel_explore_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _openSetup(
              context,
              packs: const ['describe'],
              title: 'خمّن من الوصف',
            ),
          ),
          GameEntry(
            title: 'شنوة معناها؟',
            subtitle: 'كلمات من لهجات المناطق.',
            icon: Icons.translate_rounded,
            accentColor: Colors.deepOrange,
            onTap: () => _openSetup(
              context,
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
        games: [
          GameEntry(
            title: 'برّا السالفة',
            subtitle: 'الكل ياخذ نفس الكلمة، وواحد ما يعرفهاش.',
            icon: Icons.person_search_rounded,
            accentColor: AppColors.success,
            onTap: () => _push(context, const ImpostorScreen()),
          ),
          GameEntry(
            title: 'قنبلة الكلمات',
            subtitle: 'مقطع، والتليفون يدور، والقنبلة تتفجّر.',
            icon: Icons.bolt_rounded,
            accentColor: AppColors.error,
            onTap: () => _push(context, const WordBombScreen()),
          ),
          GameEntry(
            title: 'إنسان حيوان نبات بلاد',
            subtitle: 'حرف عشوائي و60 ثانية.',
            icon: Icons.abc_rounded,
            accentColor: AppColors.primary,
            onTap: () => _push(context, const NameAnimalPlantScreen()),
          ),
          GameEntry(
            title: 'الحرف الأخير',
            subtitle: 'كلمة تبدا بآخر حرف من الكلمة اللي قبلها.',
            icon: Icons.link_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _push(context, const LastLetterScreen()),
          ),
          GameEntry(
            title: 'عدّ وبدّل',
            subtitle: 'كل رقم فيه 7 ولا من مضاعفاتو، قل «بدّل».',
            icon: Icons.onetwothree_rounded,
            accentColor: Colors.deepPurple,
            onTap: () => _push(context, const CountReplaceScreen()),
          ),
          GameEntry(
            title: 'تحدّي الدقيقة',
            subtitle: 'تحدّيات بحاجات الدار، 60 ثانية.',
            icon: Icons.home_repair_service_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _push(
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
            onTap: () => _push(
              context,
              const CardDeckScreen(
                title: 'ما تضحكش',
                instruction: 'اقرا الموقف بصوت جدّي. أوّل واحد يضحك يخسر. '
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
            onTap: () => _push(context, const ReflexScreen()),
          ),
        ],
      ),

      // Category 3: Trivia/Q&A games (Tertiary/Green personality)
      GameCategory(
        title: 'أسئلة وأجوبة',
        note: 'تريفيا، صحّ ولا غلط، وتحدّيات بيناتكم.',
        color: AppColors.tertiary,
        colorLight: AppColors.tertiary.withValues(alpha: 0.12),
        gradient: LinearGradient(
          colors: [AppColors.tertiary, AppColors.primary],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        icon: Icons.quiz_rounded,
        games: [
          GameEntry(
            title: 'تريفيا تونسية',
            subtitle: 'تاريخ، جغرافيا، رياضة، وأكل.',
            icon: Icons.quiz_rounded,
            accentColor: AppColors.tertiary,
            onTap: () => _push(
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
            onTap: () => _push(
              context,
              QuizScreen(
                title: 'صحّ ولا غلط',
                questions: _trueFalse,
              ),
            ),
          ),
          GameEntry(
            title: 'شكون أنا؟',
            subtitle: 'شخصية على الشاشة، والباقي يجاوبو بإيه ولا لا.',
            icon: Icons.help_center_rounded,
            accentColor: AppColors.secondary,
            onTap: () => _push(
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
            onTap: () => _push(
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
            onTap: () => _push(
              context,
              const TruthDareScreen(friends: false),
            ),
          ),
          GameEntry(
            title: 'حقيقة ولا تحدّي — صحاب',
            subtitle: 'نسخة للصحاب.',
            icon: Icons.celebration_rounded,
            accentColor: AppColors.error,
            onTap: () => _push(
              context,
              const TruthDareScreen(friends: true),
            ),
          ),
          GameEntry(
            title: 'عمري ما...',
            subtitle: '«عمري ما فوّتت اللواج» واللي عملها يرفع يدو.',
            icon: Icons.back_hand_rounded,
            accentColor: Colors.deepPurple,
            onTap: () => _push(
              context,
              const CardDeckScreen(
                title: 'عمري ما...',
                instruction: 'اقرا الجملة. اللي عملها يرفع يدو ويحكي الحكاية.',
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
        games: [
          GameEntry(
            title: 'كلمة اليوم',
            subtitle: 'كلمة من 5 حروف في 6 محاولات.',
            icon: Icons.grid_on_rounded,
            accentColor: Colors.deepPurple,
            onTap: () => _push(context, const WordleScreen()),
          ),
          GameEntry(
            title: 'جمّع الكلمات',
            subtitle: '16 كلمة، و4 مجموعات مخفية.',
            icon: Icons.category_rounded,
            accentColor: Colors.indigo,
            onTap: () => _push(context, const ConnectionsScreen()),
          ),
          GameEntry(
            title: 'سؤال اليوم',
            subtitle: 'سؤال تريفيا كل نهار مع سلسلة أيام.',
            icon: Icons.calendar_today_rounded,
            accentColor: Colors.purple,
            onTap: () => _push(context, const DailyQuestionScreen()),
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

  @override
  Widget build(BuildContext context) {
    final categories = _buildCategories(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('اختار لعبة'),
        surfaceTintColor: Colors.transparent,
      ),
      body: AnimatedBackground(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surface, AppColors.surface],
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              // Intro hero
              SliverToBoxAdapter(
                child: StaggeredItem(
                  index: 0,
                  child: Container(
                    margin: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppGradients.primary,
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                      boxShadow: AppShadows.level3,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                          ),
                          child: const Icon(
                            Icons.celebration_rounded,
                            color: AppColors.primaryContainer,
                            size: 36,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'أكثر من 20 لعبة للّمة. اختار اللي يناسب جوّك، والعبو كاملين من تليفون واحد.',
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.4,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Categories
              for (int catIndex = 0; catIndex < categories.length; catIndex++)
                CategorySliver(
                    category: categories[catIndex], catIndex: catIndex + 1),
            ],
          ),
        ),
      ),
    );
  }

  static void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(builder: (_) => screen),
    );
  }

  static void _openSetup(
    BuildContext context, {
    List<String>? packs,
    String? title,
  }) {
    Navigator.of(context).push(
      QaadaPageRoute<void>(
        builder: (_) => SetupScreen(
          initialPackIds: packs,
          initialMode: packs == null ? null : ChallengeMode.taboo,
          title: title,
        ),
      ),
    );
  }
}
