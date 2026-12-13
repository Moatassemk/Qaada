import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/games/card_deck_screen.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/games/last_letter_screen.dart';
import 'package:qaada/online/online_game_screen.dart';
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

void main() {
  setUpAll(_loadBundledFonts);

  Future<void> pumpHub(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const GamesHubScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('hub game opens its detail card and then setup', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('ما تقولهاش').first);
    await tester.pumpAndSettle();
    expect(find.byType(GameDetailScreen), findsOneWidget);
    expect(find.text('ابدا «ما تقولهاش»'), findsOneWidget);

    await tester.tap(find.text('ابدا «ما تقولهاش»'));
    await tester.pumpAndSettle();
    expect(find.byType(SetupScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('category tab switches the visible games', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('قعدة الصحاب').first);
    await tester.pumpAndSettle();

    expect(find.text('برّا السالفة'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('restored party game opens from hub', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('قعدة الصحاب').first);
    await tester.pumpAndSettle();
    expect(find.text('ما تضحكش'), findsWidgets);

    await tester.tap(find.text('ما تضحكش').first);
    await tester.pumpAndSettle();
    expect(find.byType(GameDetailScreen), findsOneWidget);

    await tester.tap(find.text('ابدا «ما تضحكش»'));
    await tester.pumpAndSettle();
    expect(find.byType(CardDeckScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('restored last letter opens from hub', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('أسئلة وتحدّي').first);
    await tester.pumpAndSettle();
    expect(find.text('الحرف الأخير'), findsWidgets);

    await tester.tap(find.text('الحرف الأخير').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدا «الحرف الأخير»'));
    await tester.pumpAndSettle();
    expect(find.byType(LastLetterScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('online banner opens the online room screen', (tester) async {
    await pumpHub(tester);

    await tester.tap(find.text('العبو أونلاين مع صحابكم'));
    await tester.pumpAndSettle();

    expect(find.byType(OnlineGameScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
