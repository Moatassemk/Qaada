import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/screens/setup_screen.dart';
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

Widget _app() {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    home: const GamesHubScreen(),
  );
}

Future<void> _pumpHub(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_app());
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('مدخل محرّك الكروت يفتح شاشة التجهيز', (tester) async {
    await _pumpHub(tester);

    await tester.tap(find.text('ما تقولهاش ومثّل').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(SetupScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('زرّ اللعب السريع في الأعلى يبدا لعبة', (tester) async {
    await _pumpHub(tester);

    await tester.tap(find.text('ابدأ اللعب الآن'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(GamesHubScreen), findsNothing);
    expect(tester.takeException(), isNull);

    // نفضّو الشاشة باش أي مؤقّت في اللعبة المختارة يتنحّى.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ما فماش أزرار مفضلة ولا أخيرة وهمية', (tester) async {
    await _pumpHub(tester);

    expect(find.byTooltip('المفضلة'), findsNothing);
    expect(find.byTooltip('الأخيرة'), findsNothing);
    expect(find.text('المفضلة'), findsNothing);
    expect(find.text('الأخيرة'), findsNothing);
  });
}
