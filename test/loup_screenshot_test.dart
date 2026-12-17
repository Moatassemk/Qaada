import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/loup/loup_screen.dart';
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

  testWidgets('capture loup screens', (tester) async {
    final dir = Platform.environment['QAADA_LOUP_SHOT_DIR'];
    if (dir == null || dir.isEmpty) {
      markTestSkipped('QAADA_LOUP_SHOT_DIR not set');
      return;
    }
    // بلا صوت في التست: بلوجين audioplayers ما موجودش في flutter test.
    SharedPreferences.setMockInitialValues({
      'loup_settings': jsonEncode({'sound': false}),
    });
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundaryKey = GlobalKey();

    Future<void> shot(String name) async {
      await tester.pump(const Duration(milliseconds: 700));
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> tapText(String text) async {
      final finder = find.text(text);
      if (finder.evaluate().isEmpty) return;
      await tester.ensureVisible(finder.last);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(finder.last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: const LoupGarouScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    await shot('qaada-loup-intro');
    await tapText('شوف الأدوار الـ14');
    await shot('qaada-loup-roles');
    await tapText('فهمت، نكملو');
    await shot('qaada-loup-setup');
    await tapText('وزّع الأدوار');
    await shot('qaada-loup-pass');
    // Reveal every role card.
    for (var i = 0; i < 8; i++) {
      final reveal = find.textContaining('شوف دوري');
      if (reveal.evaluate().isEmpty) break;
      await tester.tap(reveal.last, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      if (i == 0) await shot('qaada-loup-role-card');
      await tapText('فهمت، خبّي الكارت');
    }
    await tapText('ابدا الليلة الأولى');
    await shot('qaada-loup-night');
    // Drive night steps generically until morning.
    const names = ['سامي', 'نجلاء', 'أميرة', 'كريم', 'ياسمين', 'وليد', 'مروان', 'رحمة'];
    const confirms = [
      'أكّد ونرقد',
      'تعرّفنا، نرقدو',
      'شوف دورو',
      'فهمت، نرقد',
      'نمرّر ونرقد',
    ];
    for (var step = 0; step < 14; step++) {
      if (find.text('الصباح طلع').evaluate().isNotEmpty) break;
      for (final name in names.take(3)) {
        await tapText(name);
      }
      if (step == 2) await shot('qaada-loup-night-wolves');
      for (final label in confirms) {
        if (find.text(label).evaluate().isNotEmpty) {
          await tapText(label);
          break;
        }
      }
      await tester.pump(const Duration(seconds: 1));
    }
    await shot('qaada-loup-morning');
    await tapText('نبداو النقاش');
    await shot('qaada-loup-discussion');
    await tapText('نبداو التصويت');
    await shot('qaada-loup-voting');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
