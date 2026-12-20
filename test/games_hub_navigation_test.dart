import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/games/card_deck_screen.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/games/truth_dare_screen.dart';
import 'package:qaada/models.dart';
import 'package:qaada/online/loup_online_screen.dart';
import 'package:qaada/online/online_game_screen.dart';
import 'package:qaada/screens/game_screen.dart';
import 'package:qaada/screens/setup_screen.dart';
import 'package:qaada/theme.dart';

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

/// Bounded pumping: the living chechia/pulse idle loops intentionally never
/// settle, so `pumpAndSettle` would time out even though the screen is ready.
Future<void> _pumpFrames(WidgetTester tester, [int frames = 10]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(_loadBundledFonts);

  Future<void> pumpHub(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const GamesHubScreen()));
    await _pumpFrames(tester);
  }

  testWidgets('hub game opens its detail card and then setup', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('ما تقولهاش').first);
    await _pumpFrames(tester);
    expect(find.byType(GameDetailScreen), findsOneWidget);
    expect(find.text('ابدا «ما تقولهاش»'), findsOneWidget);

    await tester.tap(find.text('ابدا «ما تقولهاش»'));
    await _pumpFrames(tester);
    expect(find.byType(SetupScreen), findsOneWidget);
    expect(find.text('الأساسي'), findsOneWidget);
    expect(find.text('كمّل المثل'), findsNothing);
    expect(find.text('نوع التحدّي'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('proverbs game starts as كمّل المثل, not ما تقولهاش',
      (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const SetupScreen(
      title: 'كمّل المثل',
      initialPackIds: ['proverbs'],
      initialMode: ChallengeMode.taboo,
    )));
    await _pumpFrames(tester);
    expect(find.text('كمّل المثل'), findsOneWidget);
    expect(find.text('باكات الكلمات'), findsNothing);
    expect(find.text('نوع التحدّي'), findsNothing);

    await tester.tap(find.text('يلا نبداو'));
    await _pumpFrames(tester);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('كمّل المثل'), findsOneWidget);
    expect(find.text('ما تقولهاش!'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('every hub card game shows only its own packs', (tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final title in const [
      'على جبينك',
      'دندن الأغنية',
    ]) {
      final hubGame = hubCategories
          .expand((category) => category.games)
          .firstWhere((game) => game.title == title);
      await tester.pumpWidget(_app(hubGame.build()));
      await _pumpFrames(tester);
      expect(find.byType(SetupScreen), findsOneWidget);
      expect(find.text('باكات الكلمات'), findsNothing, reason: title);
      expect(find.text('نوع التحدّي'), findsNothing, reason: title);
      expect(find.text('كمّل المثل'), findsNothing, reason: title);
      expect(find.text('الأساسي'), findsNothing, reason: title);
      expect(find.text(title), findsWidgets, reason: title);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('category tab switches the visible games', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('قعدة الصحاب').first);
    await _pumpFrames(tester);

    expect(find.text('شكون ما يعرفش؟'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('restored party game opens from hub', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('قعدة الصحاب').first);
    await _pumpFrames(tester);
    expect(find.text('ما تضحكش'), findsWidgets);

    await tester.tap(find.text('ما تضحكش').first);
    await _pumpFrames(tester);
    expect(find.byType(GameDetailScreen), findsOneWidget);

    await tester.tap(find.text('ابدا «ما تضحكش»'));
    await _pumpFrames(tester);
    expect(find.byType(CardDeckScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('unified truth or dare opens and switches modes', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('قعدة الصحاب').first);
    await _pumpFrames(tester);
    expect(find.text('حقيقة ولا تحدّي'), findsWidgets);
    expect(find.text('حقيقة ولا تحدّي — صحاب'), findsNothing);
    expect(find.text('حقيقة ولا تحدّي — عايلة'), findsNothing);

    await tester.tap(find.text('حقيقة ولا تحدّي').first);
    await _pumpFrames(tester);
    await tester.tap(find.text('ابدا «حقيقة ولا تحدّي»'));
    await _pumpFrames(tester);

    expect(find.byType(TruthDareScreen), findsOneWidget);
    expect(find.text('عايلة'), findsOneWidget);
    expect(find.text('صحاب'), findsOneWidget);
    await tester.tap(find.text('عايلة'));
    await _pumpFrames(tester);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('online banner lets you pick the game', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('العبو أونلاين مع صحابكم'));
    await _pumpFrames(tester);
    expect(find.text('شكون نلعبو أونلاين؟'), findsOneWidget);
    expect(find.text('ذيب في الحومة — أونلاين'), findsOneWidget);
    expect(find.text('شكون ما يعرفش؟ — أونلاين'), findsOneWidget);

    await tester.tap(find.text('شكون ما يعرفش؟ — أونلاين'));
    await _pumpFrames(tester);
    expect(find.byType(OnlineGameScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('online banner opens loup online room', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('العبو أونلاين مع صحابكم'));
    await _pumpFrames(tester);
    await tester.tap(find.text('ذيب في الحومة — أونلاين'));
    await _pumpFrames(tester);

    expect(find.byType(LoupOnlineScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
