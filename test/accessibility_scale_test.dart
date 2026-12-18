import 'dart:io';
import 'package:qaada/flutter_material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/design/design.dart';
import 'package:qaada/models.dart';
import 'package:qaada/screens/game_screen.dart';
import 'package:qaada/screens/setup_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
}

Widget _appAtScale(Widget home, double scale) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
      ),
      child: Builder(
        builder: (context) => MediaQuery.withClampedTextScaling(
          maxScaleFactor: 2,
          child: child!,
        ),
      ),
    ),
    home: home,
  );
}

final _settings = GameSettings(
  teamNames: [
    'TeamName000001',
    'TeamName000002',
    'TeamName000003',
    'TeamName000004',
  ],
  mode: ChallengeMode.taboo,
  turnSeconds: 60,
  targetScore: 15,
  packs: [basicPack],
);

/// Bounded pumping: the living chechia/pulse idle loops intentionally never
/// settle, so `pumpAndSettle` would time out even though the screen is ready.
Future<void> _pumpFrames(WidgetTester tester, [int frames = 10]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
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

  testWidgets('Setup at 2x fits and passes Android accessibility guidelines',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(_appAtScale(const SetupScreen(), 2));
    await _pumpFrames(tester);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('زيد فريق'));
      await _pumpFrames(tester);
    }
    final fields = find.byType(TextField);
    for (var i = 0; i < fields.evaluate().length; i++) {
      await tester.enterText(fields.at(i), 'اسم فريق طويل $i');
    }
    tester.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await _pumpFrames(tester);

    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  testWidgets('Playing at 2x fits, preserves game buttons and card semantics',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(_appAtScale(GameScreen(settings: _settings), 2));
    await _pumpFrames(tester);
    await tester.tap(find.text('يلا نبداو!'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('صحيح'), findsOneWidget);
    expect(
      tester
          .getSize(find.widgetWithText(OutlinedButton, 'فوّت \u200E−1'))
          .height,
      greaterThanOrEqualTo(64),
    );
    expect(
      tester.getSize(find.widgetWithText(FilledButton, 'صحيح')).height,
      greaterThanOrEqualTo(64),
    );
    expect(find.bySemanticsLabel(RegExp('ممنوع تقول:')), findsOneWidget);
    expect(find.bySemanticsLabel('باقي 60 ثانية'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  test('directional arrows point with the text; check, timer and trophy do not',
      () {
    expect(
      directionalForwardIcon(TextDirection.rtl),
      Icons.arrow_back_rounded,
    );
    expect(
      directionalForwardIcon(TextDirection.ltr),
      Icons.arrow_forward_rounded,
    );
    expect(
      directionalBackIcon(TextDirection.rtl),
      Icons.arrow_forward_rounded,
    );
    expect(
      directionalBackIcon(TextDirection.ltr),
      Icons.arrow_back_rounded,
    );
    expect(
      directionalSkipIcon(TextDirection.rtl),
      Icons.skip_previous_rounded,
    );
    expect(
      directionalSkipIcon(TextDirection.ltr),
      Icons.skip_next_rounded,
    );
    expect(Icons.check_rounded.matchTextDirection, isFalse);
    expect(Icons.timer_rounded.matchTextDirection, isFalse);
    expect(Icons.emoji_events_rounded.matchTextDirection, isFalse);
  });
}
