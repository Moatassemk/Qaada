import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/loup/loup_screen.dart';
import 'package:qaada/loup/loup_widgets.dart';
import 'package:qaada/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFont(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final bytes = await file.readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Widget _app(Widget home) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      home: home,
    );

void main() {
  setUpAll(() async {
    await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
    await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot != null) {
      await _loadFont(
        'MaterialIcons',
        '$flutterRoot/bin/cache/artifacts/material_fonts/'
            'MaterialIcons-Regular.otf',
      );
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({
        // بلا صوت في التست: بلوجين audioplayers ما موجودش في flutter test.
        'loup_settings': jsonEncode({'sound': false}),
      }));

  testWidgets('لعبة كاملة: توزيع → ليل → صباح → نقاش → تصويت → نتيجة',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app(const LoupGarouScreen(seed: 7)));
    await tester.pump(const Duration(milliseconds: 500));

    Future<void> tapText(String text) async {
      final finder = find.text(text);
      expect(finder, findsWidgets, reason: 'ما لقيناش: $text');
      await tester.ensureVisible(finder.last);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(finder.last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<bool> tapIfFound(String text) async {
      final finder = find.text(text);
      if (finder.evaluate().isEmpty) return false;
      await tester.ensureVisible(finder.last);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(finder.last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 400));
      return true;
    }

    // البداية → الإعداد
    await tapText('ابدا اللعبة');
    // 8 → 6 لاعبين
    await tester.tap(find.byTooltip('نقّص').first);
    await tester.pump();
    await tester.tap(find.byTooltip('نقّص').first);
    await tester.pump();
    expect(find.text('6 لاعب'), findsWidgets);
    await tapText('وزّع الأدوار');

    // توزيع الأدوار: 6 لاعبين
    for (var i = 0; i < 6; i++) {
      final pass = find.textContaining('شوف دوري');
      expect(pass, findsOneWidget, reason: 'pass $i');
      await tester.ensureVisible(pass);
      await tester.tap(pass);
      await tester.pump(const Duration(milliseconds: 400));
      await tapText('فهمت، خبّي الكارت');
    }
    await tapText('ابدا الليلة الأولى');

    // نلعبو لين النتيجة.
    var guard = 0;
    var sawNight = false;
    var sawMorning = false;
    var sawDiscussion = false;
    var sawVote = false;
    while (guard++ < 120) {
      if (find.text('العب مرة أخرى بنفس الأسماء').evaluate().isNotEmpty) {
        break;
      }

      // الليل
      if (find.text('المقدّم: كمّل').evaluate().isNotEmpty) {
        sawNight = true;
        await tapText('المقدّم: كمّل');
        continue;
      }
      if (find.text('شوف دورو').evaluate().isNotEmpty) {
        sawNight = true;
        final tiles = find.byType(LoupPickTile);
        if (tiles.evaluate().isNotEmpty) {
          await tester.ensureVisible(tiles.first);
          await tester.tap(tiles.first, warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 200));
        }
        await tapText('شوف دورو');
        continue;
      }
      if (find.text('فهمت، نرقد').evaluate().isNotEmpty) {
        await tapText('فهمت، نرقد');
        continue;
      }
      if (find.text('أكّد ونرقد').evaluate().isNotEmpty) {
        sawNight = true;
        final tiles = find.byType(LoupPickTile);
        if (tiles.evaluate().isNotEmpty) {
          await tester.ensureVisible(tiles.first);
          await tester.tap(tiles.first, warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 200));
        }
        await tapText('أكّد ونرقد');
        continue;
      }
      if (await tapIfFound('نمرّر ونرقد')) {
        sawNight = true;
        continue;
      }
      if (await tapIfFound('تعرّفنا، نرقدو')) {
        sawNight = true;
        continue;
      }
      if (await tapIfFound('انقذ ونرقد')) {
        sawNight = true;
        continue;
      }
      if (await tapIfFound('اقتل ونرقد')) {
        sawNight = true;
        continue;
      }

      // الصباح / الصيّاد
      if (await tapIfFound('آخر طلقة متاع الصيّاد')) {
        sawMorning = true;
        await tapIfFound('مرّر بلا طلقة');
        continue;
      }
      if (await tapIfFound('نبداو النقاش')) {
        sawMorning = true;
        continue;
      }

      // النقاش
      if (await tapIfFound('نبداو التصويت')) {
        sawDiscussion = true;
        continue;
      }

      // التصويت
      final plusButtons = find.byWidgetPredicate(
        (w) =>
            w is IconButton &&
            (w.tooltip ?? '').startsWith('زيد صوت لـ'),
      );
      if (plusButtons.evaluate().isNotEmpty) {
        sawVote = true;
        await tester.ensureVisible(plusButtons.first);
        await tester.tap(plusButtons.first, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(plusButtons.first, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 150));
        final tally = find.byType(LoupCta);
        expect(tally, findsWidgets);
        await tester.tap(tally.last, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 400));
        continue;
      }

      // بعد التصويت
      if (await tapIfFound('ارقدو… الليلة الجاية')) {
        continue;
      }

      // مرحلة صامتة (دور ميت): نخلّيو المؤقّت يكمّل.
      await tester.pump(const Duration(seconds: 12));
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.text('العب مرة أخرى بنفس الأسماء'), findsOneWidget,
        reason: 'اللعبة ما وصلتش للنتيجة');
    expect(sawNight, isTrue);
    expect(sawMorning, isTrue);
    expect(sawDiscussion, isTrue);
    expect(sawVote, isTrue);
    expect(tester.takeException(), isNull);

    // «العب مرة أخرى بنفس الأسماء» ترجّع للتوزيع مباشرة.
    await tapText('العب مرة أخرى بنفس الأسماء');
    expect(find.textContaining('شوف دوري'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
