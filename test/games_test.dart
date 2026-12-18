import 'package:qaada/flutter_material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/party_content.dart';
import 'package:qaada/data/quiz_content.dart';
import 'package:qaada/games/card_deck_screen.dart';
import 'package:qaada/games/connections_screen.dart';
import 'package:qaada/games/count_replace_screen.dart';
import 'package:qaada/games/daily_question_screen.dart';
import 'package:qaada/games/five_things_screen.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/games/impostor_screen.dart';
import 'package:qaada/games/last_letter_screen.dart';
import 'package:qaada/games/name_animal_screen.dart';
import 'package:qaada/games/quiz_screen.dart';
import 'package:qaada/games/reflex_screen.dart';
import 'package:qaada/games/truth_dare_screen.dart';
import 'package:qaada/games/who_am_i_screen.dart';
import 'package:qaada/games/word_bomb_screen.dart';
import 'package:qaada/games/wordle_screen.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/screens/onboarding_screen.dart';
import 'package:qaada/screens/splash_screen.dart';
import 'package:qaada/screens/settings_screen.dart';
import 'package:qaada/theme.dart';

Widget _app(Widget home, {double scale = 1}) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    builder: (context, child) => MediaQuery(
      data:
          MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: home,
  );
}

Future<void> _loadBundledFonts() async {
  final cairo = FontLoader('Cairo')
    ..addFont(rootBundle.load('assets/fonts/Cairo-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Cairo-SemiBold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Cairo-Bold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Cairo-Black.ttf'));
  final lalezar = FontLoader('Lalezar')
    ..addFont(rootBundle.load('assets/fonts/Lalezar-Regular.ttf'));
  await Future.wait([cairo.load(), lalezar.load()]);
}

void main() {
  setUpAll(_loadBundledFonts);

  testWidgets('شاشات الألعاب تتعرض بلا أخطاء على مقاس تليفون', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final screens = <Widget>[
      const GamesHubScreen(),
      const FiveThingsScreen(),
      const ImpostorScreen(),
      const WordBombScreen(),
      const NameAnimalPlantScreen(),
      const LastLetterScreen(),
      const CountReplaceScreen(),
      const ReflexScreen(),
      const TruthDareScreen(friends: false),
      const TruthDareScreen(friends: true),
      QuizScreen(title: 'تريفيا', questions: triviaQuestions),
      const WordleScreen(),
      const ConnectionsScreen(),
      const DailyQuestionScreen(),
      CardDeckScreen(
        title: 'تحدّي الدقيقة',
        instruction: 'عندك 60 ثانية.',
        items: minuteDares,
      ),
      const WhoAmIScreen(),
      CardDeckScreen(
        title: 'ما تضحكش',
        instruction: 'حاول ما تضحكش.',
        items: laughLines,
        seconds: 30,
      ),
      CardDeckScreen(
        title: 'شكون الأكثر احتمالاً؟',
        instruction: 'صوّتو.',
        items: mostLikely,
      ),
      CardDeckScreen(
        title: 'عمري ما',
        instruction: 'اللي عملها يعترف.',
        items: neverHaveI,
      ),
      const SplashScreen(onboarded: true),
      const OnboardingScreen(),
      const SettingsScreen(),
      const HomeScreen(),
    ];

    for (final scale in [1.0, 1.2]) {
      for (final screen in screens) {
        await tester.pumpWidget(_app(screen, scale: scale));
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.runtimeType} @ $scale',
        );
        // نفضّو الشاشة باش أي مؤقّت يتنحّى.
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
