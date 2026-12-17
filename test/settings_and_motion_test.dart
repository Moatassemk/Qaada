import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/design/design.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/widgets/confetti_burst.dart';
import 'package:qaada/widgets/pulsing_timer.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    SettingsController.instance.loadFromAppSettings();
  });

  testWidgets('home settings switches update in-memory controller', (
    tester,
  ) async {
    final settings = SettingsController.instance;
    expect(settings.soundOn, isTrue);
    expect(settings.hapticsOn, isTrue);
    await settings.setSoundOn(true);
    await settings.setHapticsOn(true);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const HomeScreen(),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byTooltip('الإعدادات'));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(SwitchListTile), findsAtLeastNWidgets(2));
    await tester.tap(
      find.descendant(
        of: find.byType(SwitchListTile).first,
        matching: find.byType(Switch),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(settings.soundOn, isFalse);

    await tester.tap(
      find.descendant(
        of: find.byType(SwitchListTile).last,
        matching: find.byType(Switch),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(settings.hapticsOn, isFalse);

    expect(
      (await SharedPreferences.getInstance()).getBool('sound_on'),
      isFalse,
    );
    expect(
      (await SharedPreferences.getInstance()).getBool('haptics_on'),
      isFalse,
    );
    await settings.setSoundOn(true);
    await settings.setHapticsOn(true);
    await tester.pumpWidget(const SizedBox());
  });

  test('player settings persist to shared preferences', () async {
    final settings = SettingsController.instance;
    await settings.setSoundOn(false);
    await settings.setHapticsOn(false);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('sound_on'), isFalse);
    expect(preferences.getBool('haptics_on'), isFalse);

    await settings.setSoundOn(true);
    await settings.setHapticsOn(true);
  });

  testWidgets('timer pulse and confetti remain static with animations disabled',
      (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Center(
                  child: PulsingTimer(
                    active: true,
                    child: Text('10'),
                  ),
                ),
                ConfettiBurst(trigger: true, particleCount: 4),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('10'), findsOneWidget);
    expect(find.byType(ConfettiBurst), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
