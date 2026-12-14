import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/card_history.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/loup/loup_engine.dart';
import 'package:qaada/loup/loup_screen.dart';
import 'package:qaada/online/online_game_screen.dart';
import 'package:qaada/quick_party/quick_party_prefs.dart';
import 'package:qaada/quick_party/quick_party_screen.dart';
import 'package:qaada/reporting/card_report.dart';
import 'package:qaada/screens/settings_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _font(String family, String path) async {
  final bytes = await File(path).readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  await loader.load();
}

Widget _app(Widget home, double scale) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _font('Cairo', 'assets/fonts/Cairo-Regular.ttf');
    await _font('Cairo', 'assets/fonts/Cairo-Bold.ttf');
    await _font('Cairo', 'assets/fonts/Cairo-Black.ttf');
    await _font('Lalezar', 'assets/fonts/Lalezar-Regular.ttf');
  });

  group('corrupt SharedPreferences recovery', () {
    test('settings: wrong types fall back per key, never throw', () async {
      SharedPreferences.setMockInitialValues({
        'haptics_on': 'yes', // legacy/corrupt: String instead of bool
        'sound_on': false,
        'onboarded_v1': 1,
      });
      await AppSettings.instance.load();
      expect(AppSettings.instance.haptics, isTrue); // default
      expect(AppSettings.instance.sound, isFalse); // valid key kept
      expect(AppSettings.instance.onboarded, isFalse); // default
      // Toggling still works after recovery.
      await AppSettings.instance.setHaptics(false);
      expect(AppSettings.instance.haptics, isFalse);
      await AppSettings.instance.load();
      expect(AppSettings.instance.haptics, isFalse);
    });

    test('quick party: wrong types fall back per key', () async {
      SharedPreferences.setMockInitialValues({
        'quick_party_minutes': 'twenty',
        'quick_party_players': 6,
      });
      final prefs = await QuickPartyPrefs.load();
      expect(prefs.players, 6);
      expect(prefs.minutes, QuickPartyPrefs.defaults.minutes);
    });

    test('quick party: out-of-range values are clamped by the plan',
        () async {
      SharedPreferences.setMockInitialValues({
        'quick_party_minutes': 99999,
        'quick_party_players': -3,
      });
      final prefs = await QuickPartyPrefs.load();
      expect(prefs.minutes, lessThan(99999));
      expect(prefs.players, greaterThan(0));
    });

    test('card history: wrong type does not throw', () async {
      SharedPreferences.setMockInitialValues({'seen_cards_v1': 'oops'});
      CardHistory.seen.clear();
      await CardHistory.load();
      await CardHistory.clear();
    });

    test('card reports: broken JSON and partial entries recover', () async {
      SharedPreferences.setMockInitialValues({
        CardReportStore.storageKey: '[{"gameId": 7}, null, {"gameId":"g",'
            '"cardId":"c","secret":"yes"}]',
      });
      await CardReportStore.load(force: true);
      expect(CardReportStore.count, 1);
      SharedPreferences.setMockInitialValues({
        CardReportStore.storageKey: '{not json',
      });
      await CardReportStore.load(force: true);
      expect(CardReportStore.count, 0);
    });

    test('loup composition: unknown roles / bad types are dropped', () {
      final composition = LoupComposition.fromJson({
        'wolves': 'two',
        'specials': ['seer', 'dragon', 42, 'wolf', 'neighbor'],
      });
      expect(composition.wolves, 1);
      expect(composition.specials, {LoupRole.seer});
      final clamped = LoupComposition.fromJson({'wolves': 99});
      expect(clamped.wolves, lessThanOrEqualTo(6));
    });

    testWidgets('loup screen: corrupt prefs still open intro + setup',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'loup_player_count': 'eight',
        'loup_names': '{"not":"a list"}',
        'loup_composition': '[{"broken"',
        'loup_settings': '{"humanNarrator":"yes","discussionSeconds":"x"}',
      });
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(const LoupGarouScreen(), 1));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('رجوع'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('360x640 overflow sweep', () {
    final screens = <String, Widget Function()>{
      'games hub': () => const GamesHubScreen(),
      'settings': () => const SettingsScreen(),
      'loup intro': () => const LoupGarouScreen(),
      'online lobby': () => const OnlineGameScreen(),
      'quick party': () => const QuickPartyScreen(),
    };
    for (final scale in [1.0, 1.3]) {
      for (final screen in screens.entries) {
        testWidgets('${screen.key} at 360x640, text $scale', (tester) async {
          SharedPreferences.setMockInitialValues({});
          await AppSettings.instance.load();
          SettingsController.instance.loadFromAppSettings();
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(_app(screen.value(), scale));
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        });
      }
    }

    testWidgets('loup roles + setup at 360x640, text 1.3', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(const LoupGarouScreen(), 1.3));
      await tester.pump(const Duration(milliseconds: 400));

      Future<void> tapText(String text) async {
        final finder = find.text(text);
        expect(finder, findsWidgets, reason: text);
        await tester.ensureVisible(finder.last);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(finder.last, warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull, reason: 'after $text');
      }

      await tapText('شوف الأدوار الـ12');
      await tapText('فهمت، نكملو');
      // Stepper icon buttons carry semantics labels.
      expect(find.byTooltip('زيد'), findsWidgets);
      expect(find.byTooltip('نقّص'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
