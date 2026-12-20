import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/models.dart';
import 'package:qaada/screens/game_screen.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/screens/setup_screen.dart';
import 'package:qaada/screens/style_specimen_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/widgets/card_face.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home, double scale) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
      ),
      child: child!,
    ),
    home: home,
  );
}

GameSettings _settings() => GameSettings(
      teamNames: ['الفريق 1', 'الفريق 2'],
      mode: ChallengeMode.mixed,
      turnSeconds: 60,
      targetScore: 15,
      packs: [basicPack],
    );

Future<void> _loadFont(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Future<void> _loadAppFonts() async {
  await _loadFont('Cairo', 'assets/fonts/Cairo-Regular.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-SemiBold.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-Bold.ttf');
  await _loadFont('Cairo', 'assets/fonts/Cairo-Black.ttf');
  await _loadFont('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await _loadAppFonts();
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    SettingsController.instance.loadFromAppSettings();
    await SettingsController.instance.setSoundOn(false);
  });

  final sizes = <String, Size>{
    '360x640': const Size(360, 640),
    '412x915': const Size(412, 915),
  };
  final screens = <String, Widget Function()>{
    'الرئيسية': () => const HomeScreen(),
    'التجهيز': () => const SetupScreen(),
    'الاستعداد': () => GameScreen(settings: _settings()),
    'نموذج التصميم': () => const StyleSpecimenScreen(),
  };

  for (final size in sizes.entries) {
    for (final scale in [1.0, 1.5]) {
      for (final screen in screens.entries) {
        testWidgets('${screen.key} على ${size.key} · خط $scale',
            (tester) async {
          tester.view.physicalSize = size.value;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(_app(screen.value(), scale));
          await tester.pump(const Duration(milliseconds: 250));

          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }

  testWidgets('مراحل اللعب على 360x640 · خط 1.5', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        GameScreen(
          settings: GameSettings(
            teamNames: ['الفريق 1', 'الفريق 2'],
            mode: ChallengeMode.taboo,
            turnSeconds: 45,
            targetScore: 1,
            packs: [basicPack],
          ),
        ),
        1.5,
      ),
    );
    // نخلّيو انتقال الدخول يكمل قبل اللمس.
    await tester.pump(const Duration(milliseconds: 320));

    await tester.tap(find.text('يلا نبداو!'));
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'countdown');

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('قالها!'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'playing');

    await tester.tap(find.text('صحيح'));
    await tester.pump(const Duration(seconds: 46));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('فرصة السرقة!'), findsNothing);
    expect(find.text('شوف النتيجة'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'turn end');

    await tester.tap(find.text('شوف النتيجة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    await tester.tap(find.text('يلا نبداو!'));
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
    expect(tester.takeException(), isNull, reason: 'game over');

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('«قالها!» تختفي والجواب يظهر بزر في كروت الأمثال',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        GameScreen(
          settings: GameSettings(
            teamNames: ['الفريق 1', 'الفريق 2'],
            mode: ChallengeMode.taboo,
            turnSeconds: 45,
            targetScore: 1,
            packs: [proverbsPack],
          ),
        ),
        1.0,
      ),
    );
    await tester.pump(const Duration(milliseconds: 320));
    await tester.tap(find.text('يلا نبداو!'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    expect(find.text('قالها!'), findsNothing);
    expect(find.text('ورّي الجواب'), findsOneWidget);
    final face = tester.widget<CardFace>(find.byType(CardFace));
    expect(face.showAnswer, isFalse);
    final answer = face.card.answer!;
    expect(find.text(answer), findsNothing);

    await tester.tap(find.text('ورّي الجواب'));
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('خبّي الجواب'), findsOneWidget);
    expect(find.text(answer), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
  });
}
