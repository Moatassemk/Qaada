import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/achievements.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/data/daily_challenge.dart';
import 'package:qaada/data/game_launchers.dart';
import 'package:qaada/data/game_results.dart';
import 'package:qaada/data/game_rules.dart';
import 'package:qaada/data/game_stats.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/data/round_history.dart';
import 'package:qaada/utils/print_cards.dart';
import 'package:qaada/utils/result_share.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    GameStats.resetForTest();
    RoundHistory.resetForTest();
  });

  group('GameStats', () {
    test('recordResult tracks best, last, played and wins', () async {
      await GameStats.recordResult('تريفيا عامة', 4, won: false);
      await GameStats.recordResult('تريفيا عامة', 9, won: true);
      await GameStats.recordResult('تريفيا عامة', 6, won: true);

      expect(GameStats.bestFor('تريفيا عامة'), 9);
      expect(GameStats.lastFor('تريفيا عامة'), 6);
      expect(GameStats.playedFor('تريفيا عامة'), 3);
      expect(GameStats.winsFor('تريفيا عامة'), 2);
      expect(GameStats.hasPlayed('تريفيا عامة'), isTrue);
      expect(GameStats.hasPlayed('كلمة اليوم'), isFalse);
      final record = GameStats.notifier.value['تريفيا عامة']!;
      expect(record.best, 9);
      expect(record.last, 6);
      expect(record.played, 3);
      expect(record.wins, 2);
    });

    test('stats survive reload from storage and load is idempotent', () async {
      await GameStats.recordResult('كمّل المثل', 5, won: true);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('game_stats_v1'), isNotNull);

      GameStats.resetForTest();
      await GameStats.load();
      await GameStats.load();
      expect(GameStats.bestFor('كمّل المثل'), 5);
      expect(GameStats.playedFor('كمّل المثل'), 1);
      expect(GameStats.winsFor('كمّل المثل'), 1);
    });

    test('totals aggregate across games', () async {
      await GameStats.recordResult('أ', 3, won: true);
      await GameStats.recordResult('ب', 2, won: false);
      await GameStats.recordResult('أ', 1, won: false);
      expect(GameStats.totalPlayed, 3);
      expect(GameStats.totalWins, 1);
      expect(GameStats.uniqueGames, 2);
    });
  });

  group('RoundHistory', () {
    test('keeps newest first and caps at 30 entries', () async {
      for (var i = 0; i < 35; i++) {
        await RoundHistory.add(
          RoundEntry(
            game: 'لعبة',
            date: DateTime(2026, 1, 1, 0, i),
            teams: const ['فريق 1', 'فريق 2'],
            scores: [i, 0],
            winner: 'فريق 1',
          ),
        );
      }
      expect(RoundHistory.notifier.value.length, 30);
      expect(RoundHistory.notifier.value.first.scores.first, 34);
      expect(RoundHistory.notifier.value.last.scores.first, 5);
    });

    test('recordGameResult writes stats and history together', () async {
      await recordGameResult(
        game: 'ما تقولهاش',
        teams: const ['الفريق 1', 'الفريق 2'],
        scores: [7, 4],
        winner: 'الفريق 1',
        detail: 'تجربة',
      );
      expect(GameStats.bestFor('ما تقولهاش'), 7);
      expect(GameStats.winsFor('ما تقولهاش'), 1);
      final entry = RoundHistory.notifier.value.single;
      expect(entry.game, 'ما تقولهاش');
      expect(entry.teams, ['الفريق 1', 'الفريق 2']);
      expect(entry.scores, [7, 4]);
      expect(entry.winner, 'الفريق 1');
      expect(entry.detail, 'تجربة');
    });

    test('explicit score and won override list-derived values', () async {
      await recordGameResult(
        game: 'تحدي اليوم',
        teams: const ['نتيجة'],
        scores: const [7],
        score: 5,
        won: false,
      );
      expect(GameStats.bestFor('تحدي اليوم'), 5);
      expect(GameStats.winsFor('تحدي اليوم'), 0);
    });
  });

  group('DailyChallenge', () {
    test('same day gives the same 7 unique questions', () {
      final first = DailyChallenge.todayQuestions();
      final second = DailyChallenge.todayQuestions();
      expect(first.length, DailyChallenge.questionCount);
      expect(
        first.map((q) => q.text).toList(),
        second.map((q) => q.text).toList(),
      );
      expect(first.map((q) => q.text).toSet().length, first.length);
    });

    test('date key is zero-padded', () {
      expect(DailyChallenge.keyFor(DateTime(2026, 1, 5)), '2026-01-05');
      expect(DailyChallenge.keyFor(DateTime(2026, 12, 18)), '2026-12-18');
    });

    test('saveScore keeps the best score for today', () async {
      expect(await DailyChallenge.bestForToday(), isNull);
      await DailyChallenge.saveScore(3);
      expect(await DailyChallenge.bestForToday(), 3);
      await DailyChallenge.saveScore(2);
      expect(await DailyChallenge.bestForToday(), 3);
      await DailyChallenge.saveScore(6);
      expect(await DailyChallenge.bestForToday(), 6);
    });
  });

  group('Achievements', () {
    test('progress reflects stats and history', () async {
      var list = currentAchievements();
      expect(list.length, 6);
      expect(list.every((a) => !a.unlocked), isTrue);

      for (var i = 0; i < 10; i++) {
        await GameStats.recordResult(
          ['تحدي اليوم', 'ب', 'ج', 'د', 'هـ'][i % 5],
          1,
          won: i < 5,
        );
      }
      for (var i = 0; i < 10; i++) {
        await RoundHistory.add(
          RoundEntry(
            game: 'لعبة',
            date: DateTime(2026),
            teams: const [],
            scores: const [],
          ),
        );
      }
      list = currentAchievements();
      expect(list.every((a) => a.unlocked), isTrue);
      for (final a in list) {
        expect(a.progress, 1.0, reason: a.title);
      }
    });
  });

  group('Game rules and launchers', () {
    test('aliases resolve to canonical rule titles', () {
      expect(gameRuleTitleFor('ما تقولهاش!'), 'ما تقولهاش');
      expect(gameRuleTitleFor('تحدي اليوم'), 'تريفيا عامة');
      expect(gameRuleTitleFor('ذيب أونلاين'), 'ذيب في الحومة');
      expect(gameRuleTitleFor('قول 5 حوايج'), 'خمسة حوايج');
      expect(gameRuleTitleFor('ما فماش'), isNull);
    });

    test('every rule game launches and every hub title has rules', () {
      final titles = [
        for (final category in ruleCategories)
          for (final rule in category.games) rule.title,
      ];
      expect(titles.length, 16);
      expect(titles.toSet().length, 16);
      for (final title in titles) {
        expect(
          buildGameByTitle(title),
          isNotNull,
          reason: 'ما فماش شاشة لـ«$title»',
        );
        expect(ruleCategoryIndexForGame(title), inInclusiveRange(0, 2));
      }
      expect(buildGameByTitle('لعبة وهمية'), isNull);
    });
  });

  group('Printable cards', () {
    test('builds RTL HTML with cards and escapes content', () {
      final html = buildPrintableCardsHtml(
        [basicPack],
        date: DateTime(2026, 12, 18),
        maxPerPack: 2,
      );
      expect(html, contains('<!doctype html>'));
      expect(html, contains('dir="rtl"'));
      expect(html, contains(basicPack.name));
      expect(html, contains(basicPack.taboo.first.text));
      expect(html, contains('2026/12/18'));
      // 2 taboo + 2 charades cards.
      expect('class="card"'.allMatches(html).length, 4);
      final proverbsHtml = buildPrintableCardsHtml(
        [proverbsPack],
        maxPerPack: 1,
      );
      expect(proverbsHtml, contains('كمّل المثل'));
      expect(proverbsHtml, isNot(contains('>ما تقولهاش<')));
      expect(proverbsHtml, contains('الجواب:'));
    });
  });

  group('Share text', () {
    test('lists teams, scores, winner and extra', () {
      final text = resultShareText(
        game: 'تريفيا عامة',
        teams: const ['الفريق 1', 'الفريق 2'],
        scores: const [8, 5],
        winner: 'الفريق 1',
        extra: '10 أسئلة',
      );
      expect(text, contains('تريفيا عامة'));
      expect(text, contains('الفريق 1: 8 نقطة'));
      expect(text, contains('الفريق 2: 5 نقطة'));
      expect(text, contains('الرابح: الفريق 1'));
      expect(text, contains('10 أسئلة'));
    });
  });
}
