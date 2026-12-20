import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/game_results.dart';
import 'package:qaada/data/game_stats.dart';
import 'package:qaada/data/round_history.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/games/quiz_screen.dart';
import 'package:qaada/screens/game_rules_screen.dart';
import 'package:qaada/screens/settings_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/game_rules_help.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    home: home,
  );
}

Future<void> _pumpFrames(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    await _loadBundledFonts();
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    SettingsController.instance.loadFromAppSettings();
  });

  setUp(() {
    GameStats.resetForTest();
    RoundHistory.resetForTest();
  });

  testWidgets('rules help button opens the matching rule', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Center(child: GameRulesHelpButton(title: 'تريفيا عامة')),
        ),
      ),
    );
    await _pumpFrames(tester, 4);
    expect(find.byTooltip('القواعد'), findsOneWidget);
    expect(find.text('؟'), findsOneWidget);

    await tester.tap(find.byTooltip('القواعد'));
    await _pumpFrames(tester);
    expect(find.byType(GameRulesScreen), findsOneWidget);
    expect(find.text('تريفيا عامة'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rules help button hides for unknown titles', (tester) async {
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: Center(child: GameRulesHelpButton(title: 'لعبة وهمية')),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('؟'), findsNothing);
    expect(find.byTooltip('القواعد'), findsNothing);
  });

  testWidgets('rules search filters and starts the game', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const GameRulesScreen()));
    await _pumpFrames(tester, 6);

    await tester.enterText(find.byType(TextField), 'تريفيا');
    await _pumpFrames(tester, 4);
    expect(find.text('تريفيا عامة'), findsOneWidget);
    expect(find.text('ابدأ اللعبة'), findsOneWidget);
    expect(find.text('ذيب في الحومة'), findsNothing);

    await tester.tap(find.text('ابدأ اللعبة'));
    await _pumpFrames(tester, 8);
    expect(find.byType(QuizScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rules search shows empty state for no match', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const GameRulesScreen()));
    await _pumpFrames(tester, 4);
    await tester.enterText(find.byType(TextField), 'كلمة ما فماش');
    await _pumpFrames(tester, 4);
    expect(find.textContaining('ما لقيناش'), findsOneWidget);
    expect(find.text('ابدأ اللعبة'), findsNothing);
  });

  testWidgets('settings sound toggle persists', (tester) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const SettingsScreen()));
    await _pumpFrames(tester, 8);

    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('الصوت والجوّ'), findsOneWidget);
    expect(find.text('أصوات اللعبة'), findsOneWidget);
    expect(SettingsController.instance.soundOn, isTrue);

    await tester.tap(find.byType(Switch).first);
    await _pumpFrames(tester, 4);
    expect(SettingsController.instance.soundOn, isFalse);
    expect(
      (await SharedPreferences.getInstance()).getBool('sound_on'),
      isFalse,
    );

    await SettingsController.instance.setSoundOn(true);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('settings tools entries are listed and open', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const SettingsScreen()));
    await _pumpFrames(tester, 6);

    await tester.scrollUntilVisible(
      find.text('تحدي اليوم'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _pumpFrames(tester, 4);
    expect(find.text('تحدي اليوم'), findsOneWidget);
    expect(find.text('الإنجازات والشارات'), findsOneWidget);
    expect(find.text('سجل الجولات'), findsOneWidget);
    expect(find.text('بطاقات للطباعة'), findsOneWidget);
    expect(find.text('قواعد الألعاب'), findsOneWidget);
  });

  testWidgets('hub shows tool shortcuts and persisted game stats', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await recordGameResult(
      game: 'ما تقولهاش',
      teams: const ['الفريق 1', 'الفريق 2'],
      scores: const [7, 4],
      winner: 'الفريق 1',
    );

    await tester.pumpWidget(_app(const GamesHubScreen()));
    await _pumpFrames(tester);

    expect(find.text('تحدي اليوم'), findsOneWidget);
    expect(find.text('الإنجازات'), findsOneWidget);
    expect(find.text('السجل'), findsOneWidget);
    expect(find.textContaining('آخر نتيجة 7'), findsWidgets);
    expect(find.textContaining('الأفضل 7'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
