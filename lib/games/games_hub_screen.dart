import 'package:flutter/material.dart';

import '../data/party_content.dart';
import '../data/quiz_content.dart';
import '../models.dart';
import '../screens/setup_screen.dart';
import '../theme.dart';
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

/// كل الألعاب، مقسّمين حسب قدّاش تتعب فيهم.
class GamesHubScreen extends StatelessWidget {
  const GamesHubScreen({super.key});

  static final List<TriviaQuestion> _trueFalse = [
    for (final (question, answer) in trueFalseQuestions)
      TriviaQuestion(question, const ['صحّ', 'غلط'], answer ? 0 : 1),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اختار لعبة')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const _Intro(),
            _Section(
              title: 'نفس محرّك قعدة',
              note: 'محتوى جديد فوق نفس اللعبة: فرق، وقت، ونقاط.',
              tiles: [
                _GameTile(
                  icon: Icons.style_rounded,
                  title: 'ما تقولهاش ومثّل',
                  subtitle: 'اللعبة الأصلية: باك الأساسي، رمضان، وخليط.',
                  onTap: () => _openSetup(context),
                ),
                _GameTile(
                  icon: Icons.face_rounded,
                  title: 'خمّن اللي على جبينك',
                  subtitle: 'التليفون على الجبين، والفريق يوصفلك.',
                  onTap: () => _openSetup(
                    context,
                    packs: const ['forehead'],
                    title: 'خمّن اللي على جبينك',
                  ),
                ),
                _GameTile(
                  icon: Icons.format_quote_rounded,
                  title: 'كمّل المثل',
                  subtitle: 'نص المثل الشعبي، والفريق يكمّلو.',
                  onTap: () => _openSetup(
                    context,
                    packs: const ['proverbs'],
                    title: 'كمّل المثل',
                  ),
                ),
                _GameTile(
                  icon: Icons.music_note_rounded,
                  title: 'دندن الأغنية',
                  subtitle: 'دندن بلا كلمات، والفريق يخمّن العنوان.',
                  onTap: () => _openSetup(
                    context,
                    packs: const ['songs'],
                    title: 'دندن الأغنية',
                  ),
                ),
                _GameTile(
                  icon: Icons.timer_rounded,
                  title: 'قول 5 حاجات',
                  subtitle: 'فئة و10 ثواني.',
                  onTap: () => _push(context, const FiveThingsScreen()),
                ),
                _GameTile(
                  icon: Icons.travel_explore_rounded,
                  title: 'خمّن من الوصف',
                  subtitle: 'ولاية، أكلة ولا بلاصة.',
                  onTap: () => _openSetup(
                    context,
                    packs: const ['describe'],
                    title: 'خمّن من الوصف',
                  ),
                ),
                _GameTile(
                  icon: Icons.translate_rounded,
                  title: 'شنوة معناها؟',
                  subtitle: 'كلمات من لهجات المناطق.',
                  onTap: () => _openSetup(
                    context,
                    packs: const ['dialect'],
                    title: 'شنوة معناها؟',
                  ),
                ),
              ],
            ),
            _Section(
              title: 'لعب جماعي بتليفون واحد',
              note: 'الكل يلعب من نفس الشاشة.',
              tiles: [
                _GameTile(
                  icon: Icons.person_search_rounded,
                  title: 'برّا السالفة',
                  subtitle: 'الكل ياخذ نفس الكلمة، وواحد ما يعرفهاش.',
                  onTap: () => _push(context, const ImpostorScreen()),
                ),
                _GameTile(
                  icon: Icons.bolt_rounded,
                  title: 'قنبلة الكلمات',
                  subtitle: 'مقطع، والتليفون يدور، والقنبلة تتفجّر.',
                  onTap: () => _push(context, const WordBombScreen()),
                ),
                _GameTile(
                  icon: Icons.abc_rounded,
                  title: 'إنسان حيوان نبات بلاد',
                  subtitle: 'حرف عشوائي و60 ثانية.',
                  onTap: () => _push(context, const NameAnimalPlantScreen()),
                ),
                _GameTile(
                  icon: Icons.link_rounded,
                  title: 'الحرف الأخير',
                  subtitle: 'كلمة تبدا بآخر حرف من الكلمة اللي قبلها.',
                  onTap: () => _push(context, const LastLetterScreen()),
                ),
                _GameTile(
                  icon: Icons.onetwothree_rounded,
                  title: 'عدّ وبدّل',
                  subtitle: 'كل رقم فيه 7 ولا من مضاعفاتو، قل «بدّل».',
                  onTap: () => _push(context, const CountReplaceScreen()),
                ),
                _GameTile(
                  icon: Icons.home_repair_service_rounded,
                  title: 'تحدّي الدقيقة',
                  subtitle: 'تحدّيات بحاجات الدار، 60 ثانية.',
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
                _GameTile(
                  icon: Icons.sentiment_very_dissatisfied_rounded,
                  title: 'ما تضحكش',
                  subtitle: 'مواقف مضحكة، وأوّل واحد يضحك يخسر.',
                  onTap: () => _push(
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
                _GameTile(
                  icon: Icons.flash_on_rounded,
                  title: 'ريفلكس',
                  subtitle: 'الشاشة تولّي خضراء، وأسرع واحد يضغط.',
                  onTap: () => _push(context, const ReflexScreen()),
                ),
              ],
            ),
            _Section(
              title: 'أسئلة وأجوبة',
              note: 'تريفيا، صحّ ولا غلط، وتحدّيات بيناتكم.',
              tiles: [
                _GameTile(
                  icon: Icons.quiz_rounded,
                  title: 'تريفيا تونسية',
                  subtitle: 'تاريخ، جغرافيا، رياضة، وأكل.',
                  onTap: () => _push(
                    context,
                    QuizScreen(
                      title: 'تريفيا تونسية',
                      questions: triviaQuestions,
                    ),
                  ),
                ),
                _GameTile(
                  icon: Icons.rule_rounded,
                  title: 'صحّ ولا غلط',
                  subtitle: 'أسئلة سريعة بين الفرق.',
                  onTap: () => _push(
                    context,
                    QuizScreen(
                      title: 'صحّ ولا غلط',
                      questions: _trueFalse,
                    ),
                  ),
                ),
                _GameTile(
                  icon: Icons.help_center_rounded,
                  title: 'شكون أنا؟',
                  subtitle: 'شخصية على الشاشة، والباقي يجاوبو بإيه ولا لا.',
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
                _GameTile(
                  icon: Icons.groups_rounded,
                  title: 'شكون الأكثر احتمالًا؟',
                  subtitle: '«شكون فينا باش يفوت اللواج؟» والكل يشير.',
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
                _GameTile(
                  icon: Icons.family_restroom_rounded,
                  title: 'حقيقة ولا تحدّي — عايلة',
                  subtitle: 'نسخة عائلية.',
                  onTap: () => _push(
                    context,
                    const TruthDareScreen(friends: false),
                  ),
                ),
                _GameTile(
                  icon: Icons.celebration_rounded,
                  title: 'حقيقة ولا تحدّي — صحاب',
                  subtitle: 'نسخة للصحاب.',
                  onTap: () => _push(
                    context,
                    const TruthDareScreen(friends: true),
                  ),
                ),
                _GameTile(
                  icon: Icons.back_hand_rounded,
                  title: 'عمري ما...',
                  subtitle: '«عمري ما فوّتت اللواج» واللي عملها يرفع يدو.',
                  onTap: () => _push(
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
            _Section(
              title: 'تتلعب وحدك',
              note: 'لعب سريع بلا فرق.',
              tiles: [
                _GameTile(
                  icon: Icons.grid_on_rounded,
                  title: 'كلمة اليوم',
                  subtitle: 'كلمة من 5 حروف في 6 محاولات.',
                  onTap: () => _push(context, const WordleScreen()),
                ),
                _GameTile(
                  icon: Icons.category_rounded,
                  title: 'جمّع الكلمات',
                  subtitle: '16 كلمة، و4 مجموعات مخفية.',
                  onTap: () => _push(context, const ConnectionsScreen()),
                ),
                _GameTile(
                  icon: Icons.calendar_today_rounded,
                  title: 'سؤال اليوم',
                  subtitle: 'سؤال تريفيا كل نهار مع سلسلة أيام.',
                  onTap: () => _push(context, const DailyQuestionScreen()),
                ),
              ],
            ),
            _Section(
              title: 'كل واحد على تليفونو',
              note: 'يحتاج سيرفر.',
              tiles: [
                _GameTile(
                  icon: Icons.wifi_rounded,
                  title: 'غرف بكود: مافيا، جاسوس، رسم وتخمين',
                  subtitle: 'مشروع كبير. مؤجّل لين تنجح الألعاب الأولى.',
                  onTap: null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  void _openSetup(
    BuildContext context, {
    List<String>? packs,
    String? title,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SetupScreen(
          initialPackIds: packs,
          initialMode: packs == null ? null : ChallengeMode.taboo,
          title: title,
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.deepBlue, AppColors.blue],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Row(
        children: [
          Icon(Icons.celebration_rounded, color: AppColors.gold, size: 40),
          SizedBox(width: 14),
          Expanded(
            child: Text(
'أكثر من 20 لعبة للّمة. اختار اللي يناسب جوّك، والعبو كاملين من تليفون واحد.',
              style: TextStyle(
                fontSize: 16,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.note,
    required this.tiles,
  });

  final String title;
  final String note;
  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Lalezar',
              fontSize: 28,
              color: AppColors.ink,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(
            note,
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ),
        for (final tile in tiles) ...[tile, const SizedBox(height: 8)],
      ],
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.blue.withValues(alpha: 0.12),
                  child: Icon(icon, color: AppColors.blue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                if (enabled)
                  const Icon(Icons.chevron_left_rounded, color: Colors.black26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
