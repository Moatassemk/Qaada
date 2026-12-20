import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/models.dart';
import 'package:qaada/screens/game_screen.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/theme.dart';

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    debugShowCheckedModeBanner: false,
    home: home,
  );
}

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

/// Loads the real icon font so the captures show icons, not empty boxes.
/// Skipped silently when the SDK font is not on this machine.
Future<void> _loadMaterialIcons() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final candidates = <String>[
    if (flutterRoot != null)
      '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    '${File(Platform.resolvedExecutable).parent.parent.parent.path}'
        '/material_fonts/materialicons-regular.otf',
  ];
  for (final candidate in candidates) {
    if (File(candidate).existsSync()) {
      await _loadFont('MaterialIcons', candidate);
      return;
    }
  }
}

Future<void> _shot(WidgetTester tester, GlobalKey key, String path) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  // toImage needs real async, so it must run outside the fake clock.
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
    await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
    await _loadMaterialIcons();
  });

  testWidgets('capture home and win screen', (tester) async {
    Directory('build/brand').createSync(recursive: true);
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final homeKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(key: homeKey, child: _app(const HomeScreen())),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    await _shot(tester, homeKey, 'build/brand/home_brand.png');

    final winKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: winKey,
        child: _app(
          GameScreen(
            settings: GameSettings(
              teamNames: const ['الفريق 1', 'الفريق 2'],
              mode: ChallengeMode.taboo,
              turnSeconds: 45,
              targetScore: 1,
              packs: [basicPack],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    await tester.tap(find.text('يلّ نبداو!'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    await tester.tap(find.text('صحيح'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 46));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    await tester.tap(find.text('الدور الجاي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    await tester.tap(find.text('يلّ نبداو!'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    await tester.pump(const Duration(seconds: 46));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    await tester.tap(find.text('الدور الجاي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('مبروك للفريق'), findsOneWidget);
    await _shot(tester, winKey, 'build/brand/win_screen.png');

    await tester.pumpWidget(const SizedBox());
  });
}
