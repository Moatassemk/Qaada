import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/data/cards.dart';
import 'package:qaada/data/packs.dart';
import 'package:qaada/game_controller.dart';
import 'package:qaada/models.dart';

GameSettings _settings({
  int target = 15,
  List<CardPack>? packs,
}) =>
    GameSettings(
      teamNames: const ['أ', 'ب'],
      mode: ChallengeMode.taboo,
      turnSeconds: 60,
      targetScore: target,
      packs: packs ?? [basicPack],
    );

void main() {
  test('فوّت ينقّص نقطة لكن النقاط ما تنزلش تحت 0', () {
    final c = GameController(_settings());
    c.startTurn();
    c.markSkipped();
    c.endTurn();
    expect(c.scores[0], 0);
    c.dispose();
  });

  test('قالها تنقّص نقطة لفريق الشارح وتعطي نقطة للخصم وتبدّل الكارت', () {
    final c = GameController(_settings());
    c.startTurn();
    final first = c.currentCard;
    c.markFoul();
    expect(c.turnFouls, 1);
    expect(c.turnNet, -1);
    expect(c.phase, GamePhase.playing);
    expect(c.scores[1], 1);
    expect(c.currentCard, isNot(first));
    c.endTurn();
    expect(c.scores[0], 0);
    expect(c.scores[1], 1);
    expect(c.turnFouls, 1);
    c.dispose();
  });

  test('«قالها!» ما تخدمش على كارت بلا كلمات ممنوعة', () {
    final c = GameController(_settings(packs: [proverbsPack]));
    c.startTurn();
    final first = c.currentCard;
    expect(first!.forbidden, isEmpty);
    expect(first.answer, isNotEmpty);
    c.markFoul();
    expect(c.turnFouls, 0);
    expect(c.scores[1], 0);
    expect(c.currentCard, first);
    c.dispose();
  });

  test('تراجع بعد «قالها» يرجّع نقطة الخصم والكارت', () {
    final c = GameController(_settings());
    c.startTurn();
    final first = c.currentCard;
    c.markFoul();
    expect(c.scores[1], 1);
    c.undoLast();
    expect(c.turnFouls, 0);
    expect(c.scores[1], 0);
    expect(c.currentCard, first);
    c.dispose();
  });

  test('تراجع يرجّع الكارت والعدّاد', () {
    final c = GameController(_settings());
    c.startTurn();
    final first = c.currentCard;
    c.markCorrect();
    expect(c.turnCorrect, 1);
    expect(c.canUndo, isTrue);
    expect(c.currentCard, isNot(first));

    c.undoLast();
    expect(c.turnCorrect, 0);
    expect(c.currentCard, first);
    expect(c.canUndo, isFalse);
    c.dispose();
  });

  test('العد التنازلي يبدا من 3', () {
    final c = GameController(_settings());
    c.startCountdown();
    expect(c.phase, GamePhase.countdown);
    expect(c.countdown, 3);
    c.startTurn();
    expect(c.phase, GamePhase.playing);
    c.dispose();
  });

  testWidgets('العد التنازلي يبدا اللعب بوحدو', (tester) async {
    final c = GameController(_settings());
    c.startCountdown();
    await tester.pump(const Duration(milliseconds: 2300));
    expect(c.phase, GamePhase.playing);
    expect(c.currentCard, isNotNull);
    c.dispose();
  });

  test('كل الفرق تلعب نفس عدد الأدوار قبل ما يربح واحد', () {
    final c = GameController(_settings(target: 3));
    c.startTurn();
    c.markCorrect();
    c.markCorrect();
    c.markCorrect();
    c.endTurn();
    expect(c.scores[0], 3);
    expect(c.winner, isNull);

    // الفريق الثاني عندو دور.
    c.continueAfterTurn();
    expect(c.currentTeam, 1);
    expect(c.phase, GamePhase.ready);
    c.startTurn();
    c.endTurn();
    c.continueAfterTurn();

    expect(c.winner, 0);
    expect(c.phase, GamePhase.gameOver);
    expect(c.dare, isNotEmpty);
    c.dispose();
  });

  test('التعادل في الهدف يعطي لفة إضافية', () {
    final c = GameController(_settings(target: 2));

    c.startTurn();
    c.markCorrect();
    c.markCorrect();
    c.endTurn();
    c.continueAfterTurn();

    c.startTurn();
    c.markCorrect();
    c.markCorrect();
    c.endTurn();
    c.continueAfterTurn();

    expect(c.winner, isNull);
    expect(c.currentTeam, 0);
    expect(c.phase, GamePhase.ready);
    expect(c.turnsPlayed, 2);
    c.dispose();
  });

  test('كان ما فما حتّى رابح، الدور يعدّي للفريق الجاي', () {
    final c = GameController(_settings());
    c.startTurn();
    c.markCorrect();
    c.endTurn();
    expect(c.scores[0], 1);
    expect(c.winner, isNull);
    c.continueAfterTurn();
    expect(c.currentTeam, 1);
    expect(c.phase, GamePhase.ready);
    c.dispose();
  });

  test('الكروت تجي من الباكات المختارة برك', () {
    final c = GameController(_settings(packs: [ramadanPack]));
    c.startTurn();
    for (var i = 0; i < 30; i++) {
      expect(ramadanPack.taboo.contains(c.currentCard), isTrue);
      c.markCorrect();
    }
    c.dispose();
  });

  test('الكروت سليمة: 3 ممنوعات في الأساسي ورمضان، وما فماش تكرار', () {
    for (final pack in allPacks) {
      expect(
        pack.taboo.length + pack.charades.length,
        greaterThan(0),
        reason: pack.name,
      );
      final packWords = [
        for (final card in [...pack.taboo, ...pack.charades]) card.text,
      ];
      expect(packWords.toSet().length, packWords.length, reason: pack.name);
      for (final card in pack.taboo) {
        expect(card.text, isNotEmpty);
        // باكات المحرّك الأصلي عندها 3 كلمات ممنوعة لكل كارت.
        if (pack.id == 'basic' || pack.id == 'ramadan') {
          expect(card.forbidden.length, 3, reason: card.text);
          expect(card.forbidden.contains(card.text), isFalse,
              reason: card.text);
        }
      }
    }
    // العدد الإجمالي للكروت أصبح أكبر بكثير بعد إضافة محتوى كثير.
    final totalCards = allPacks.fold<int>(
      0,
      (sum, pack) => sum + pack.taboo.length + pack.charades.length,
    );
    expect(totalCards, greaterThan(250)); // العدد الفعلي 263+
    expect(dares, isNotEmpty);
  });
}
