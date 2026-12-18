import 'package:qaada/flutter_material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/quick_party/quick_party_plan.dart';
import 'package:qaada/quick_party/quick_party_prefs.dart';
import 'package:qaada/quick_party/quick_party_screen.dart';
import 'package:qaada/screens/home_screen.dart';
import 'package:qaada/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<QuickPartyGame> _games(QuickPartyPlan plan) => [
      for (final station in plan.stations) station.game,
    ];

void main() {
  group('quick party sequence logic', () {
    test('station count grows with duration for every group size', () {
      for (var players = 2; players <= 8; players++) {
        final counts = [
          for (final minutes in quickPartyDurations)
            buildQuickPartyPlan(
              players: players,
              minutes: minutes,
            ).stations.length,
        ];
        expect(counts, [3, 5, 6], reason: 'players=$players');
      }
    });

    test('every station is playable by the chosen group size', () {
      for (var players = 2; players <= 8; players++) {
        for (final minutes in quickPartyDurations) {
          final plan = buildQuickPartyPlan(players: players, minutes: minutes);
          for (final station in plan.stations) {
            expect(
              quickPartyMinPlayers(station.game),
              lessThanOrEqualTo(players),
              reason: '${station.game} with $players players',
            );
          }
        }
      }
    });

    test('duo never gets team or impostor games', () {
      for (final minutes in quickPartyDurations) {
        final games = _games(buildQuickPartyPlan(players: 2, minutes: minutes));
        expect(games, isNot(contains(QuickPartyGame.impostor)));
        expect(games, isNot(contains(QuickPartyGame.taboo)));
        expect(games, isNot(contains(QuickPartyGame.charades)));
        expect(games, isNot(contains(QuickPartyGame.mostLikely)));
      }
    });

    test('groups of 4+ get the flagship arc ending in impostor', () {
      for (final players in [4, 5, 6, 7, 8]) {
        for (final minutes in quickPartyDurations) {
          final plan = buildQuickPartyPlan(players: players, minutes: minutes);
          expect(plan.stations.first.game, QuickPartyGame.mostLikely);
          expect(plan.stations.first.phase, QuickPartyPhase.warmup);
          expect(plan.stations.last.game, QuickPartyGame.impostor);
          expect(plan.stations.last.phase, QuickPartyPhase.finale);
        }
      }
    });

    test('30 minutes for a group covers all six flagship games', () {
      final games = _games(buildQuickPartyPlan(players: 5, minutes: 30));
      expect(
        games.toSet(),
        containsAll([
          QuickPartyGame.mostLikely,
          QuickPartyGame.taboo,
          QuickPartyGame.charades,
          QuickPartyGame.impostor,
          QuickPartyGame.wordBomb,
          QuickPartyGame.fiveThings,
        ]),
      );
    });

    test('repeated games are marked as encores', () {
      final plan = buildQuickPartyPlan(players: 2, minutes: 30);
      final encores = plan.stations.where((s) => s.isEncore).toList();
      expect(encores, hasLength(3));
      expect(plan.stations.first.isEncore, isFalse);
    });

    test('out-of-range input is clamped and snapped', () {
      final plan = buildQuickPartyPlan(players: 99, minutes: 24);
      expect(plan.players, 8);
      expect(plan.minutes, 20);
      final small = buildQuickPartyPlan(players: 0, minutes: 1);
      expect(small.players, 2);
      expect(small.minutes, 10);
    });

    test('estimated minutes stay near the chosen budget', () {
      for (var players = 2; players <= 8; players++) {
        for (final minutes in quickPartyDurations) {
          final plan = buildQuickPartyPlan(players: players, minutes: minutes);
          expect(
            plan.estimatedMinutes,
            inInclusiveRange(minutes ~/ 2, minutes + 8),
            reason: 'players=$players minutes=$minutes',
          );
        }
      }
    });
  });

  group('quick party prefs', () {
    test('defaults, then round-trips the last choice', () async {
      SharedPreferences.setMockInitialValues({});
      expect((await QuickPartyPrefs.load()).minutes, 20);
      await QuickPartyPrefs.save(minutes: 30, players: 6);
      final loaded = await QuickPartyPrefs.load();
      expect(loaded.minutes, 30);
      expect(loaded.players, 6);
    });
  });

  group('quick party widget flow', () {
    Widget app({QuickPartyPrefs? prefs}) {
      return MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildAppTheme(),
        home: QuickPartyScreen(
          initialPrefs: prefs ?? const QuickPartyPrefs(minutes: 10, players: 4),
          stationBuilder: (station) => Scaffold(
              appBar: AppBar(),
              body: Center(child: Text('لعبة ${station.game.name}'))),
        ),
      );
    }

    // Idle chechia/background motion never settles, so pump bounded time.
    Future<void> settle(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> goBack(WidgetTester tester) async {
      await tester.tap(find.byType(BackButton).first);
      await settle(tester);
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await settle(tester);
      await tester.tap(find.text(text));
      await settle(tester);
    }

    testWidgets('setup previews stations and choice updates the plan', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(app());
      await settle(tester);
      expect(find.text('قدّاش عندكم وقت؟'), findsOneWidget);
      expect(find.textContaining('شكون ما يعرفش؟'), findsWidgets);

      await tapText(tester, '30 دقايق');
      expect(find.textContaining('خمسة حوايج'), findsWidgets);
      expect(find.textContaining('حوالي 22 دقايق'), findsOneWidget);
    });

    testWidgets('start, play, transition, skip, finish, summary', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(app());
      await settle(tester);

      await tapText(tester, 'ابدا القعدة');
      expect(find.text('المحطة الأولى'), findsOneWidget);
      expect(find.text('المحطة 1 من 3'), findsOneWidget);

      // Play station 1 in the fake game, then come back.
      await tapText(tester, 'ابدا المحطة');
      expect(find.text('لعبة mostLikely'), findsOneWidget);
      await goBack(tester);
      expect(find.text('المحطة الجاية'), findsOneWidget);
      expect(find.text('المحطة 2 من 3'), findsOneWidget);

      // Skip station 2.
      await tapText(tester, 'فوّت المحطة');
      expect(find.text('المحطة 3 من 3'), findsOneWidget);

      // Play the finale and land on the summary.
      await tapText(tester, 'ابدا المحطة');
      expect(find.text('لعبة impostor'), findsOneWidget);
      await goBack(tester);
      expect(find.text('وفات القعدة!'), findsOneWidget);
      expect(find.textContaining('لعبتو 2 محطة'), findsOneWidget);
      expect(find.textContaining('فوّتو 1'), findsOneWidget);

      // Restart returns to setup.
      await tapText(tester, 'قعدة أخرى');
      expect(find.text('قدّاش عندكم وقت؟'), findsOneWidget);
    });

    testWidgets('exit before playing pops, exit after playing summarizes', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildAppTheme(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => QuickPartyScreen(
                        initialPrefs: const QuickPartyPrefs(
                          minutes: 10,
                          players: 4,
                        ),
                        stationBuilder: (station) => Scaffold(
                          appBar: AppBar(),
                          body: Center(
                            child: Text('لعبة ${station.game.name}'),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('افتح'),
                ),
              ),
            ),
          ),
        ),
      );
      await tapText(tester, 'افتح');
      await tapText(tester, 'ابدا القعدة');

      // Exit with nothing played: confirm, then back home.
      await tester.tap(find.byTooltip('اخرج من القعدة'));
      await settle(tester);
      expect(find.text('تخرج من القعدة؟'), findsOneWidget);
      await tapText(tester, 'اخرج');
      expect(find.text('افتح'), findsOneWidget);

      // Play one station, then exit: early summary.
      await tapText(tester, 'افتح');
      await tapText(tester, 'ابدا القعدة');
      await tapText(tester, 'ابدا المحطة');
      await goBack(tester);
      await tester.tap(find.byTooltip('اخرج من القعدة'));
      await settle(tester);
      await tapText(tester, 'اخرج');
      expect(find.text('وقّفنا هنا، أما الجوّ صار!'), findsOneWidget);
      expect(find.textContaining('لعبتو 1 محطة'), findsOneWidget);
    });

    testWidgets('home shows the quick party entry and opens it', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildAppTheme(),
          home: const HomeScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.text('قعدة سريعة'), findsOneWidget);
      await tester.ensureVisible(find.text('قعدة سريعة'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('قعدة سريعة'));
      await settle(tester);
      expect(find.text('قدّاش عندكم وقت؟'), findsOneWidget);
    });
  });
}
