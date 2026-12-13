import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/brand/interactive_qaada_chechia.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/theme.dart';

Future<void> _loadFonts() async {
  final cairo = FontLoader('Cairo')
    ..addFont(rootBundle.load('assets/fonts/Cairo-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Cairo-SemiBold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Cairo-Bold.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Cairo-Black.ttf'));
  final lalezar = FontLoader('Lalezar')
    ..addFont(rootBundle.load('assets/fonts/Lalezar-Regular.ttf'));
  await Future.wait([cairo.load(), lalezar.load()]);

  final materialIcons = File(
    '${Platform.environment['HOME']}/workspace/tools/flutter/bin/cache/'
    'artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (materialIcons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(
        Future.value(
          ByteData.sublistView(materialIcons.readAsBytesSync()),
        ),
      );
    await loader.load();
  }
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/$name');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  testWidgets('renders interactive chechia proof states', (tester) async {
    await _loadFonts();
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildAppTheme(),
        home: RepaintBoundary(
          key: boundaryKey,
          child: const HomeScreen(),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _capture(tester, boundaryKey, 'qaada-chechia-idle.png');

    await tester.tap(find.byType(InteractiveQaadaChechia));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    await _capture(tester, boundaryKey, 'qaada-chechia-cheer.png');

    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.longPress(find.byType(InteractiveQaadaChechia));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    await _capture(tester, boundaryKey, 'qaada-chechia-shh.png');

    await tester.pumpWidget(const SizedBox());
  });
}
