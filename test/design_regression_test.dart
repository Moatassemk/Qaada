import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/games/game_ui.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/models.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/screens/splash_screen.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/card_face.dart';

Widget _app(Widget child, Size size, double scale) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: w!,
      ),
      home: child,
    );

void main() {
  setUpAll(() async {
    for (final f in ['Cairo-Regular','Cairo-Bold','Cairo-Black']) {
      final file = File('assets/fonts/$f.ttf');
      if (file.existsSync()) {
        final loader = FontLoader('Cairo')..addFont(Future.value(ByteData.sublistView(await file.readAsBytes())));
        await loader.load();
      }
    }
    final lalezar = File('assets/fonts/Lalezar-Regular.ttf');
    if (lalezar.existsSync()) {
      final loader = FontLoader('Lalezar')..addFont(Future.value(ByteData.sublistView(await lalezar.readAsBytes())));
      await loader.load();
    }
  });
  for (final size in [const Size(360, 640), const Size(412, 915), const Size(320, 568)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('taboo card no overflow $size x$scale', (t) async {
        t.view.physicalSize = size; t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        const card = GameCard.taboo('دار', ['بناء', 'لون', 'حائط', 'سكن', 'باب']);
        await t.pumpWidget(_app(Scaffold(body: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(height: size.height * 0.52, child: CardFace(card: card)),
        )), size, scale));
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull);
        expect(find.text('ممنوع تقول:'), findsOneWidget);
      });
      testWidgets('home+hub no overflow $size x$scale', (t) async {
        t.view.physicalSize = size; t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(_app(const HomeScreen(), size, scale));
        for (var i=0;i<20;i++) { await t.pump(const Duration(milliseconds: 100)); }
        expect(t.takeException(), isNull);
        // Original composition: quick party + start + rules, no bottom nav.
        expect(find.text('قعدة سريعة'), findsWidgets);
        expect(find.text('ابدا اللعب'), findsOneWidget);
        expect(find.text('صحابي'), findsNothing);
        final btn = t.widget<BigButton>(find.byType(BigButton));
        btn.onPressed?.call();
        for (var i=0;i<25;i++) { await t.pump(const Duration(milliseconds: 100)); }
        expect(find.byType(GamesHubScreen), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  }

  for (final size in [const Size(412, 915), const Size(360, 640), const Size(320, 568)]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('hub+detail+splash no overflow $size x$scale', (t) async {
        t.view.physicalSize = size; t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(_app(const GamesHubScreen(), size, scale));
        for (var i=0;i<15;i++) { await t.pump(const Duration(milliseconds: 100)); }
        expect(t.takeException(), isNull);
        for (final cat in hubCategories) {
          await t.pumpWidget(_app(GameDetailScreen(category: cat, initialIndex: cat.games.length - 1), size, scale));
          for (var i=0;i<15;i++) { await t.pump(const Duration(milliseconds: 100)); }
          expect(t.takeException(), isNull, reason: cat.title);
        }
        await t.pumpWidget(_app(const SplashScreen(onboarded: true), size, scale));
        for (var i=0;i<10;i++) { await t.pump(const Duration(milliseconds: 100)); }
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('hub party cards readable large, scrollable, no overflow', (t) async {
    t.view.physicalSize = const Size(412, 915); t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const GamesHubScreen(), const Size(412, 915), 1.3));
    for (var i=0;i<15;i++) { await t.pump(const Duration(milliseconds: 100)); }
    await t.tap(find.text('قعدة الصحاب').first);
    for (var i=0;i<15;i++) { await t.pump(const Duration(milliseconds: 100)); }
    expect(t.takeException(), isNull);
    final title = t.widget<Text>(find.text('ذيب في الحومة').first);
    expect(title.style!.fontSize, greaterThanOrEqualTo(18));
    await t.scrollUntilVisible(find.text('بومبة الكلمة'), 200,
        scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)));
    for (var i=0;i<10;i++) { await t.pump(const Duration(milliseconds: 100)); }
    expect(find.text('بومبة الكلمة'), findsWidgets);
    expect(t.takeException(), isNull);
  });
}
