import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/flutter_material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qaada/data/cards.dart';
import 'package:qaada/data/content/themed_packs.dart';
import 'package:qaada/data/daily_challenge.dart';
import 'package:qaada/data/game_results.dart';
import 'package:qaada/data/game_rules.dart';
import 'package:qaada/theme.dart';
import 'package:qaada/games/daily_challenge_screen.dart';
import 'package:qaada/games/game_ui.dart';
import 'package:qaada/games/games_hub_screen.dart';
import 'package:qaada/models.dart';
import 'package:qaada/screens/achievements_screen.dart';
import 'package:qaada/screens/print_cards_screen.dart';
import 'package:qaada/screens/rounds_history_screen.dart';
import 'package:qaada/screens/rules_page.dart';
import 'package:qaada/screens/settings_screen.dart';
import 'package:qaada/screens/setup_screen.dart';
import 'package:qaada/settings.dart';
import 'package:qaada/settings_controller.dart';
import 'package:qaada/utils/printable_cards.dart';
import 'package:qaada/utils/result_share.dart';

Widget _app(Widget child) => MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildAppTheme(),
      home: child,
    );

Future<void> _resetResults() async {
  SharedPreferences.setMockInitialValues({});
  await GameResults.instance.load(force: true);
  await GameResults.instance.clearAll();
}

void main() {
  setUp(() async {
    await _resetResults();
  });

  group('نتائج الجولات والإنجازات', () {
    test('تسجيل جولة، أفضل نتيجة، السجل، والإنجازات', () async {
      final unlocked = await GameResults.instance.record(
        gameId: 'trivia',
        gameTitle: 'تريفيا عامة',
        summary: 'الفريق 1 ربح · 15–12',
        score: 15,
        won: true,
        teams: const ['الفريق 1', 'الفريق 2'],
        scores: const [15, 12],
        winnerName: 'الفريق 1',
      );
      expect(unlocked, contains('first_round'));

      await GameResults.instance.record(
        gameId: 'trivia',
        gameTitle: 'تريفيا عامة',
        summary: 'الفريق 2 ربح · 18–14',
        score: 18,
        won: true,
        teams: const ['الفريق 1', 'الفريق 2'],
        scores: const [14, 18],
        winnerName: 'الفريق 2',
      );

      final results = GameResults.instance;
      expect(results.bestScoreFor('trivia'), 18);
      expect(results.latestFor('trivia')?.summary, contains('18–14'));
      expect(results.completedRounds, 2);
      expect(results.totalWins, 2);
      expect(results.history.first.gameId, 'trivia');
    });

    test('أفضل نتيجة ما تنقصش، والسجل يتحفظ ويتقرا', () async {
      await GameResults.instance.record(
        gameId: 'wordle',
        gameTitle: 'كلمة اليوم',
        summary: 'فزت في 4/6',
        score: 3,
        won: true,
      );
      await GameResults.instance.record(
        gameId: 'wordle',
        gameTitle: 'كلمة اليوم',
        summary: 'خسارة',
        score: 0,
        won: false,
      );
      expect(GameResults.instance.bestScoreFor('wordle'), 3);
      await GameResults.instance.load(force: true);
      expect(GameResults.instance.bestScoreFor('wordle'), 3);
      expect(GameResults.instance.history.length, 2);
    });

    test('إنجازات: 5 فوزات و10 جولات ومستكشف الألعاب', () async {
      for (var i = 0; i < 10; i++) {
        await GameResults.instance.record(
          gameId: ['trivia', 'wordle', 'connections', 'reflex', 'taboo'][i % 5],
          gameTitle: 'لعبة $i',
          summary: 'ربح',
          score: i,
          won: true,
        );
      }
      final unlocked = GameResults.instance.unlockedAchievementIds;
      expect(
          unlocked,
          containsAll([
            'first_round',
            'ten_rounds',
            'five_wins',
            'ten_wins',
            'explorer'
          ]));
    });

    test('سلسلة تحدي اليوم والإنجاز اليومي', () async {
      final day = DateTime(2026, 12, 16);
      await GameResults.instance.recordDaily(
        dateKey: GameResults.dateKey(day),
        score: 5,
        playedAt: day,
      );
      expect(GameResults.instance.dailyStreak(now: day), 1);
      expect(
        GameResults.instance.unlockedAchievementIds,
        contains('daily_perfect'),
      );
      final previous = day.subtract(const Duration(days: 1));
      await GameResults.instance.recordDaily(
        dateKey: GameResults.dateKey(previous),
        score: 3,
        playedAt: previous,
      );
      expect(GameResults.instance.dailyStreak(now: day), 2);
      expect(GameResults.instance.dailyScoreForDateKey('2026-12-16'), 5);
    });

    test('تخزين خربان ما يطيّحش التطبيق', () async {
      SharedPreferences.setMockInitialValues({
        GameResults.storageKey: '{not json',
      });
      await GameResults.instance.load(force: true);
      expect(GameResults.instance.history, isEmpty);
      expect(GameResults.instance.isLoaded, isTrue);
    });
  });

  group('قواعد اللعبة', () {
    test('قائمة القواعد تغطي كل ألعاب الهب وزر «؟» موجود', () {
      for (final category in hubCategories) {
        for (final game in category.games) {
          final rule = gameRuleFor(id: game.id, title: game.title);
          expect(rule.steps, isNotEmpty, reason: game.title);
        }
      }
      expect(gameRuleCatalog.length, greaterThanOrEqualTo(17));
      expect(gameRuleFor(id: 'daily_challenge').title, 'تحدّي اليوم');
    });

    testWidgets('صفحة القواعد: بحث + زر ابدأ اللعبة', (tester) async {
      await tester.pumpWidget(_app(const GameRulesPage()));
      await tester.pump();
      expect(find.byKey(const ValueKey('rules-search')), findsOneWidget);
      expect(find.text('ما تقولهاش'), findsWidgets);

      await tester.enterText(
        find.byKey(const ValueKey('rules-search')),
        'تحدّي اليوم',
      );
      await tester.pump();
      expect(find.text('تحدّي اليوم'), findsWidgets);

      await tester
          .tap(find.byKey(const ValueKey('rules-start-daily_challenge')));
      await tester.pump();
      await tester.pump();
      expect(find.byType(DailyChallengeScreen), findsOneWidget);
    });

    testWidgets('زر «؟» داخل شاشة اللعب يفتح القواعد', (tester) async {
      await tester.pumpWidget(
        _app(
          const GamePage(
            title: 'تريفيا عامة',
            gameId: 'trivia',
            child: SizedBox(height: 200),
          ),
        ),
      );
      await tester.tap(find.byTooltip('قواعد اللعبة'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('قواعد'), findsWidgets);
      expect(find.text('فهمت، نكمّلو'), findsOneWidget);
    });
  });

  group('إعدادات اللعب', () {
    test('قيم افتراضية وتخزين', () async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsController.instance;
      settings.loadFromAppSettings();
      expect(settings.turnSeconds, 60);
      expect(settings.teamCount, 2);
      expect(settings.targetScore, 15);
      await settings.setTurnSeconds(90);
      await settings.setTeamCount(4);
      await settings.setTargetScore(20);
      expect(settings.turnSeconds, 90);
      expect(settings.teamCount, 4);
      expect(settings.targetScore, 20);
      final reloaded = AppSettings.instance;
      await reloaded.load();
      expect(reloaded.defaultTurnSeconds, 90);
      expect(reloaded.defaultTeamCount, 4);
      expect(reloaded.defaultTargetScore, 20);
    });

    testWidgets('التجهيز يبدا بالقيم اللي في إعدادات اللعب', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsController.instance;
      await settings.setTurnSeconds(90);
      await settings.setTeamCount(4);
      await settings.setTargetScore(20);
      settings.loadFromAppSettings();
      await tester.pumpWidget(_app(const SetupScreen(title: 'ما تقولهاش')));
      await tester.pump();
      expect(find.text('الفريق 4'), findsOneWidget);
      expect(find.text('90 ثانية'), findsOneWidget);
      expect(find.text('20 نقطة'), findsOneWidget);
      await settings.setTurnSeconds(60);
      await settings.setTeamCount(2);
      await settings.setTargetScore(15);
    });

    testWidgets('شاشة الإعدادات فيها إعدادات اللعب والصوت', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(_app(const SettingsScreen()));
      await tester.pump();
      expect(find.text('إعدادات اللعب'), findsOneWidget);
      expect(find.text('مدة الجولة'), findsOneWidget);
      expect(find.text('عدد الفرق'), findsOneWidget);
      expect(find.text('النقاط للفوز'), findsOneWidget);
      expect(find.text('الصوت والاهتزاز'), findsOneWidget);
      expect(find.text('90 ثانية'), findsOneWidget);
    });
  });

  group('تحدّي اليوم', () {
    test('نفس الأسئلة لنفس التاريخ ونفس العدد', () {
      final day = DateTime(2026, 12, 16);
      final a = dailyChallengeQuestions(day);
      final b = dailyChallengeQuestions(day);
      expect(a.length, dailyChallengeQuestionCount);
      expect(
        a.map((q) => q.text).toList(),
        b.map((q) => q.text).toList(),
      );
      final other = dailyChallengeQuestions(DateTime(2026, 12, 17));
      expect(
        a.map((q) => q.text).toList(),
        isNot(other.map((q) => q.text).toList()),
      );
    });

    testWidgets('العب 5 أسئلة، النتيجة تتسجّل وتتشارك', (tester) async {
      final day = DateTime(2026, 12, 16);
      final questions = dailyChallengeQuestions(day);
      await tester.pumpWidget(_app(DailyChallengeScreen(now: day)));
      await tester.pump();
      await tester.pump();
      expect(find.text('تحدّي اليوم'), findsOneWidget);
      expect(find.text(questions.first.text), findsOneWidget);

      for (var i = 0; i < questions.length; i++) {
        await tester.tap(find.text(questions[i].options[questions[i].answer]));
        await tester.pump();
        await tester.tap(
          find.byWidgetPredicate(
            (w) =>
                w is BigButton &&
                (w.label == 'السؤال اللي بعدو' || w.label == 'شوف النتيجة'),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('نتيجة تحدي اليوم'), findsOneWidget);
      expect(GameResults.instance.dailyScoreForDateKey('2026-12-16'), 5);
      expect(find.textContaining('من 5'), findsOneWidget);
    });
  });

  group('مشاركة النتيجة كصورة', () {
    testWidgets('توليد PNG والشارك ياخذ الصورة والنص', (tester) async {
      final data = ResultShareData(
        gameTitle: 'ما تقولهاش',
        headline: 'مبروك للفريق',
        winnerName: 'الفريق 2',
        scores: const [('الفريق 1', 12), ('الفريق 2', 15)],
        detail: 'الهدف 15 نقطة',
        playedAt: DateTime(2026, 12, 16),
      );
      final png = await tester.runAsync(() => renderResultCardPng(data));
      expect(png, isNotNull);
      expect(png!.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      expect(data.shareText, contains('الفريق 2'));

      String? capturedText;
      await tester.runAsync(() async {
        debugResultSharer = (d, bytes, text) async {
          expect(bytes.length, greaterThan(1000));
          capturedText = text;
        };
        await shareResultCard(data);
        debugResultSharer = null;
      });
      expect(capturedText, contains('ما تقولهاش'));
    });
  });

  group('حزم الكلمات الإضافية', () {
    test('العايلة، الرياضة، تونس القديمة موجودين ومعاهم كروت', () {
      expect(allPacks.map((p) => p.id),
          containsAll(['family', 'sports', 'old_tunis']));
      expect(curatedSetupPacks.map((p) => p.id),
          containsAll(['family', 'sports', 'old_tunis']));
      for (final pack in extraThemedPacks) {
        expect(pack.name, isNotEmpty);
        expect(pack.taboo.length, greaterThanOrEqualTo(24));
        expect(pack.charades.length, greaterThanOrEqualTo(24));
      }
      expect(familyPack.name, 'العايلة');
      expect(sportsPack.name, 'الرياضة');
      expect(oldTunisPack.name, 'تونس القديمة');
    });
  });

  group('وضع بلا تليفون', () {
    test('اختيار البطاقات وتوليد PDF', () async {
      final cards = selectPrintableCards(
        packs: [basicPack],
        kind: 1,
        count: 10,
      );
      expect(cards.length, 10);
      expect(cards.every((c) => c.kindLabel == 'ما تقولهاش'), isTrue);
      expect(
        cards.every((c) => c.forbidden.isNotEmpty),
        isTrue,
      );
      final mixed =
          selectPrintableCards(packs: [familyPack], kind: 0, count: 4);
      expect(mixed.map((c) => c.kindLabel).toSet(), {'ما تقولهاش', 'مثّل'});
    });

    testWidgets('زر PDF يشارك ملف فيه %PDF', (tester) async {
      await tester.pumpWidget(_app(const PrintCardsScreen()));
      await tester.pump();
      expect(find.text('وضع بلا تليفون'), findsOneWidget);
      final pdfBytes = <int>[];
      await tester.runAsync(() async {
        debugPdfSharer = (name, bytes) async {
          expect(name, 'qaada_cards.pdf');
          pdfBytes.addAll(bytes);
        };
        final cards = selectPrintableCards(
          packs: [basicPack],
          kind: 0,
          count: 9,
        );
        final bytes = await buildPrintableCardsPdf(cards);
        await debugPdfSharer?.call('qaada_cards.pdf', bytes);
        debugPdfSharer = null;
      });
      expect(pdfBytes.sublist(0, 4), [37, 80, 68, 70]);
    });

    testWidgets('زر «ولّد PDF» فالشاشة يشارك الملف', (tester) async {
      await tester.pumpWidget(_app(const PrintCardsScreen()));
      await tester.pump();
      await tester.tap(find.text('2 صفحة • 18 بطاقة'));
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('generate-print-pdf')),
      );
      await tester.pump();
      String? sharedName;
      var sharedLength = 0;
      await tester.runAsync(() async {
        debugPdfSharer = (name, bytes) async {
          sharedName = name;
          sharedLength = bytes.length;
        };
        await tester.tap(find.byKey(const ValueKey('generate-print-pdf')));
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        debugPdfSharer = null;
      });
      await tester.pump();
      expect(sharedName, 'qaada_cards.pdf');
      expect(sharedLength, greaterThan(1000));
    });
  });

  group('شاشات السجل والإنجازات', () {
    testWidgets('السجل يعرض الجولات والإنجازات تتعرض', (tester) async {
      await GameResults.instance.record(
        gameId: 'taboo',
        gameTitle: 'ما تقولهاش',
        summary: 'الفريق 1 ربح · 15–10',
        score: 15,
        won: true,
        teams: const ['الفريق 1', 'الفريق 2'],
        scores: const [15, 10],
      );
      await tester.pumpWidget(_app(const RoundsHistoryScreen()));
      await tester.pump();
      expect(find.text('سجل الجولات'), findsOneWidget);
      expect(find.text('ما تقولهاش'), findsOneWidget);
      expect(find.text('الفريق 1 ربح · 15–10'), findsOneWidget);

      await tester.pumpWidget(_app(const AchievementsScreen()));
      await tester.pump();
      expect(find.text('إنجازاتي'), findsOneWidget);
      expect(find.text('أول قعدة'), findsOneWidget);
    });
  });
}
