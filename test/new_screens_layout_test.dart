import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/flutter_material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:qaada/data/game_results.dart';
import 'package:qaada/games/daily_challenge_screen.dart';
import 'package:qaada/screens/achievements_screen.dart';
import 'package:qaada/screens/game_rules_sheet.dart';
import 'package:qaada/screens/print_cards_screen.dart';
import 'package:qaada/screens/rounds_history_screen.dart';
import 'package:qaada/screens/rules_page.dart';
import 'package:qaada/screens/settings_screen.dart';
import 'package:qaada/theme.dart';

void main() {
  testWidgets('البلايص والخطوط الكبار: الشاشات الجديدة بلا overflow',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await GameResults.instance.load(force: true);
    await GameResults.instance.clearAll();
    await GameResults.instance.record(
      gameId: 'taboo',
      gameTitle: 'ما تقولهاش',
      summary: 'الفريق 1 ربح · 15–10',
      score: 15,
      won: true,
      teams: const ['الفريق 1', 'الفريق 2'],
      scores: const [15, 10],
    );
    final screens = <String, Widget Function()>{
      'history': () => const RoundsHistoryScreen(),
      'achievements': () => const AchievementsScreen(),
      'print': () => const PrintCardsScreen(),
      'rules': () => const GameRulesPage(),
      'settings': () => const SettingsScreen(),
      'daily': () => DailyChallengeScreen(now: DateTime(2026, 12, 16)),
      'sheet': () => Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showGameRulesSheet(context, gameId: 'taboo'),
                  child: const Text('فتح'),
                ),
              ),
            ),
          ),
    };
    var failures = 0;
    for (final size in const [Size(360, 640), Size(412, 915)]) {
      for (final scale in const [1.0, 1.5, 2.0]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        for (final entry in screens.entries) {
          await tester.pumpWidget(MaterialApp(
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
            home: entry.value(),
          ));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          if (entry.key == 'sheet') {
            await tester.ensureVisible(find.text('فتح'));
            await tester.pump();
            await tester.tap(find.text('فتح'), warnIfMissed: false);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
          }
          final error = tester.takeException();
          if (error != null) {
            failures++;
            debugPrint('LAYOUT_ERROR ${entry.key} $size x$scale: $error');
          }
        }
      }
    }
    tester.view.reset();
    expect(failures, 0);
  });
}
