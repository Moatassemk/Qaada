import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/games/game_ui.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/models.dart';
import 'package:qaada/screens/home_screen.dart';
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
}
