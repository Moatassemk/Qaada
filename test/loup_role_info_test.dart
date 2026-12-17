import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/loup/loup_engine.dart';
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
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('نقطة التعجب تفتح popup فيه شرح كل دور', (tester) async {
    for (final role in LoupRole.values) {
      await tester.pumpWidget(
        _app(Scaffold(body: Center(child: LoupRoleInfoButton(role: role)))),
      );
      await tester.pump();
      await tester.tap(find.byType(LoupRoleInfoButton));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(role.title), findsOneWidget, reason: role.title);
      expect(find.text(role.teamTitle), findsOneWidget, reason: role.title);
      expect(find.text(role.ability), findsOneWidget, reason: role.title);
      expect(find.text(role.wakeInfo), findsOneWidget, reason: role.title);
      await tester.tap(find.text('فهمت'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(role.ability), findsNothing, reason: role.title);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('أسماء الأدوار في الإعدادات كاملة و popup يخدم في شاشة صغيرة',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const LoupGarouScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    final start = find.text('ابدا اللعبة');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('جهّز الحومة'), findsOneWidget);

    // Scroll through setup so all 12 role rows get laid out.
    final list = find.byType(ListView).first;
    final seen = <LoupRole>{};
    for (var i = 0; i < 12 && seen.length < LoupRole.values.length; i++) {
      for (final role in LoupRole.values) {
        final title = find.text(role.title);
        if (title.evaluate().isNotEmpty) {
          seen.add(role);
          final paragraph = tester.renderObject<RenderParagraph>(title.last);
          expect(paragraph.didExceedMaxLines, isFalse, reason: role.title);
          expect(
            find.byTooltip('شرح دور ${role.title}'),
            findsOneWidget,
            reason: role.title,
          );
        }
      }
      await tester.drag(list, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(seen, containsAll(LoupRole.values));

    // The long lone-wolf name is fully readable and opens its popup.
    await tester.dragUntilVisible(
      find.byTooltip('شرح دور الذيب الوحداني'),
      list,
      const Offset(0, -120),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byTooltip('شرح دور الذيب الوحداني'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text(LoupRole.loneWolf.ability), findsOneWidget);
    expect(find.text(LoupRole.loneWolf.wakeInfo), findsOneWidget);
    await tester.tap(find.text('فهمت'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(LoupRole.loneWolf.ability), findsNothing);
  });

  testWidgets('شاشة كشف الدور تعمّر الشاشة والزر ثابت في الأسفل',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const LoupGarouScreen()));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('ابدا اللعبة'));
    await tester.tap(find.text('ابدا اللعبة'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('وزّع الأدوار'));
    await tester.tap(find.text('وزّع الأدوار'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.textContaining('شوف دوري'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('دورك يا سامي'), findsOneWidget);
    expect(tester.getSize(find.byType(LoupBackground)), const Size(360, 640));
    final cta = find.ancestor(
      of: find.text('فهمت، خبّي الكارت'),
      matching: find.byType(LoupCta),
    );
    expect(cta, findsOneWidget);
    final rect = tester.getRect(cta);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(640));
    expect(tester.takeException(), isNull);
  });
}
