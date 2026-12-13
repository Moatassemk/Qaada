import 'dart:io';

import 'package:flutter/material.dart';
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
import 'package:qaada/games/word_bomb_screen.dart';
import 'package:qaada/games/wordle_screen.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/screens/onboarding_screen.dart';
import 'package:qaada/screens/settings_screen.dart';
import 'package:qaada/theme.dart';

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('Tajawal', 'assets/fonts/Tajawal-Regular.ttf');
  await _loadFont('Tajawal', 'assets/fonts/Tajawal-Bold.ttf');
  await _loadFont('Tajawal', 'assets/fonts/Tajawal-ExtraBold.ttf');
  await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
}

Widget _app(Widget home, {double scale = 1}) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
      ),
      child: child!,
    ),
    home: home,
  );
}

void main() {
  setUpAll(_loadFonts);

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
      const CardDeckScreen(
        title: 'تحدّي الدقيقة',
        instruction: 'عندك 60 ثانية.',
        items: minuteDares,
      ),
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
