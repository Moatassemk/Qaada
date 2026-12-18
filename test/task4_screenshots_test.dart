import 'dart:io';
import 'dart:ui' as ui;

import 'package:qaada/flutter_material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/models.dart';
import 'package:qaada/screens/game_screen.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/screens/setup_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _capturePhase = 'after';

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
  await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
  await _loadMaterialIcons();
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

GameSettings _settings() => GameSettings(
      teamNames: [
        'TeamName000001',
        'TeamName000002',
        'TeamName000003',
        'TeamName000004',
      ],
      mode: ChallengeMode.taboo,
      turnSeconds: 60,
      targetScore: 1,
      packs: [basicPack],
    );

Widget _app(Widget home, double textScale, GlobalKey boundaryKey) {
  return RepaintBoundary(
    key: boundaryKey,
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: home,
    ),
  );
}

Future<void> _saveShot(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String name,
) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('docs/screenshots/$_capturePhase/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _enterPlaying(WidgetTester tester) async {
  await tester.tap(find.text('يلا نبداو!'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _enterTurnEnd(WidgetTester tester) async {
  await _enterPlaying(tester);
  await tester.pump(const Duration(seconds: 61));
  await tester.pump(const Duration(milliseconds: 300));
  if (find.text('ما سرقوهاش').evaluate().isNotEmpty) {
    await tester.tap(find.text('ما سرقوهاش'));
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _enterGameOver(WidgetTester tester) async {
  for (var team = 0; team < 4; team++) {
    if (team > 0) {
      final nextButton = find.text('شوف النتيجة').evaluate().isNotEmpty
          ? find.text('شوف النتيجة')
          : find.text('الدور الجاي');
      await tester.tap(nextButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    await _enterPlaying(tester);
    if (team == 0) {
      await tester.tap(find.text('صحيح'));
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 61));
    await tester.pump(const Duration(milliseconds: 300));
    if (find.text('ما سرقوهاش').evaluate().isNotEmpty) {
      await tester.tap(find.text('ما سرقوهاش'));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }
  await tester.tap(find.text('الدور الجاي'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await _loadFonts();
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    SettingsController.instance.loadFromAppSettings();
    await SettingsController.instance.setSoundOn(false);
  });

  const screens = [
    'home',
    'setup',
    'ready',
    'playing',
    'turn_end',
    'game_over'
  ];
  const sizes = {
    '360x640': Size(360, 640),
    '412x915': Size(412, 915),
  };

  for (final screen in screens) {
    for (final size in sizes.entries) {
      for (final scale
          in size.key == '360x640' ? [1.0, 1.5, 2.0] : [1.0, 1.5]) {
        testWidgets(
          'capture $_capturePhase $screen ${size.key} scale $scale',
          (tester) async {
            tester.view.physicalSize = size.value;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final home = switch (screen) {
              'home' => const HomeScreen(),
              'setup' => const SetupScreen(),
              _ => GameScreen(settings: _settings()),
            };
            final boundaryKey = GlobalKey();
            await tester.pumpWidget(_app(home, scale, boundaryKey));
            await tester.pump(const Duration(milliseconds: 700));

            if (screen == 'setup' && _capturePhase == 'after') {
              await tester.tap(find.text('زيد فريق'));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 220));
              await tester.tap(find.text('زيد فريق'));
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 220));
              final fields = find.byType(TextField);
              for (var index = 0; index < fields.evaluate().length; index++) {
                await tester.enterText(
                  fields.at(index),
                  'TeamName00000${index + 1}',
                );
              }
              tester.testTextInput.hide();
              FocusManager.instance.primaryFocus?.unfocus();
              await tester.pump(const Duration(milliseconds: 250));
            }

            switch (screen) {
              case 'playing':
                await _enterPlaying(tester);
              case 'turn_end':
                await _enterTurnEnd(tester);
              case 'game_over':
                await _enterGameOver(tester);
            }

            await tester.pump(const Duration(milliseconds: 350));
            final errors = <Object>[];
            Object? error;
            while ((error = tester.takeException()) != null) {
              errors.add(error!);
            }
            if (_capturePhase == 'after') {
              expect(errors, isEmpty, reason: 'Unexpected layout exception');
            }
            await _saveShot(
              tester,
              boundaryKey,
              '${screen}_${size.key}_${scale.toStringAsFixed(1)}x',
            );
            await tester.pumpWidget(const SizedBox());
          },
        );
      }
    }

    testWidgets('ready countdown delays the game timer until it completes',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester
          .pumpWidget(_app(GameScreen(settings: _settings()), 1, GlobalKey()));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.tap(find.text('يلا نبداو!'));
      await tester.pump();

      expect(find.text('3'), findsOneWidget);
      expect(find.text('صحيح'), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('1'), findsOneWidget);
      expect(find.text('صحيح'), findsNothing);

      await tester.pump(const Duration(milliseconds: 999));
      expect(find.text('1'), findsOneWidget);
      expect(find.text('صحيح'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('صحيح'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });
  }
}
