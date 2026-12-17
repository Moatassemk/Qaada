import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/brand/interactive_qaada_chechia.dart';
import 'package:qaada/design/brand/qaada_logo.dart';
import 'package:qaada/games/game_ui.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/loup/loup_screen.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/models.dart';
import 'package:qaada/screens/game_screen.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/screens/settings_screen.dart';
import 'package:qaada/screens/splash_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/animated_background.dart';
import 'package:qaada/widgets/fun_motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bool _capture = bool.fromEnvironment('CAPTURE_BRAND');

Future<void> _loadFont(String family, String path) async {
  if (!File(path).existsSync()) return;
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Widget _app(Widget home, GlobalKey key) {
  return RepaintBoundary(
    key: key,
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      builder: (context, child) => Stack(
        children: [
          const Positioned.fill(
            child: AnimatedBackground(
              gradient: AppGradients.surface,
              child: SizedBox.expand(),
            ),
          ),
          child!,
        ],
      ),
      home: home,
    ),
  );
}

Future<void> _shot(WidgetTester tester, GlobalKey key, String name) async {
  if (!_capture) return;
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(
      '${Platform.environment['HOME']}/workspace/your_files/qaada-brand-proof-v5/$name.png',
    );
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    SettingsController.instance.loadFromAppSettings();
    await SettingsController.instance.setSoundOn(false);
    await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
    await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
    await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root != null) {
      await _loadFont(
        'MaterialIcons',
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
    }
  });

  testWidgets('approved identity: logo, icon, interactive chechia talks',
      (tester) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(
      _app(
        const Scaffold(
          body: AnimatedBackground(
            gradient: AppGradients.night,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InteractiveQaadaChechia(size: 240),
                  SizedBox(height: 16),
                  QaadaLogoMark(
                    size: 150,
                    variant: QaadaLogoVariant.icon,
                  ),
                ],
              ),
            ),
          ),
        ),
        key,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byType(InteractiveQaadaChechia));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('يلا نلعبو؟'), findsOneWidget);
    await _shot(tester, key, 'logo-icon-chechia');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('brand applies across home hub settings game loup splash',
      (tester) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final screens = <String, Widget>{
      'splash': const SplashScreen(onboarded: true),
      'home': const HomeScreen(),
      'hub': const GamesHubScreen(),
      'settings': const SettingsScreen(),
      'game': GamePage(
        title: 'ما تقولهاش!',
        child: Column(
          children: [
            const PaperCard(
              child: Text(
                'حريرة',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(height: 16),
            BigButton(label: 'عرفها!', onPressed: () {}),
            const SizedBox(height: 12),
            const QaadaStateCard(
              title: 'ما فما شيء توّة',
              message: 'جرّب مرة أخرى بعد شوية',
            ),
          ],
        ),
      ),
      'loup': const LoupGarouScreen(),
      'loup-detail': GameDetailScreen(
        category: hubCategories[1],
        initialIndex: 1,
      ),
      'taboo-gameplay': GameScreen(
        settings: GameSettings(
          teamNames: const ['الفريق الأحمر', 'الفريق الأزرق'],
          mode: ChallengeMode.taboo,
          turnSeconds: 60,
          targetScore: 10,
          packs: [basicPack],
        ),
      ),
    };

    for (final entry in screens.entries) {
      final key = GlobalKey();
      await tester.pumpWidget(_app(entry.value, key));
      final pumps = entry.key == 'splash' ? 5 : 8;
      for (var i = 0; i < pumps; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      if (entry.key == 'taboo-gameplay') {
        await tester.tap(find.text('يلا نبداو!'));
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await _shot(tester, key, entry.key);
      expect(tester.takeException(), isNull, reason: entry.key);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });
}
