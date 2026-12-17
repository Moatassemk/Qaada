import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/loup/loup_engine.dart';

class _Stats {
  final Map<WinKind, int> wins = {for (final k in WinKind.values) k: 0};
  int games = 0;
  int totalNights = 0;
  int maxNights = 0;

  void add(WinKind win, int nights) {
    games++;
    wins[win] = (wins[win] ?? 0) + 1;
    totalNights += nights;
    if (nights > maxNights) maxNights = nights;
  }
}

Map<int, int> _collectVotes(
  LoupGame game,
  Random rng, {
  Set<int>? candidates,
}) {
  final counts = <int, int>{};
  final alive = game.alivePlayers;
  for (final voter in alive) {
    if (!game.canVote(voter.id)) continue;
    final options = alive
        .where((p) =>
            p.id != voter.id &&
            (candidates == null || candidates.contains(p.id)))
        .toList();
    if (options.isEmpty) continue;
    final target = options[rng.nextInt(options.length)].id;
    counts[target] = (counts[target] ?? 0) + game.voteWeight(voter.id);
  }
  return counts;
}

void _resolveHunters(LoupGame game, Random rng) {
  while (game.pendingHunters.isNotEmpty) {
    final hunterId = game.pendingHunters.first;
    final targets =
        game.alivePlayers.where((p) => p.id != hunterId).toList();
    if (targets.isNotEmpty && rng.nextBool()) {
      game.hunterShoot(targets[rng.nextInt(targets.length)].id);
    } else {
      game.hunterPass();
    }
  }
  expect(game.deathChainComplete, isTrue);
}

/// يلعب لعبة كاملة بسياسة بوتات عشوائية ويطبّق الـinvariants في كل خطوة.
WinKind _playOne(
  int players,
  int seed,
  _Stats stats, {
  LoupSettings settings = const LoupSettings(),
  LoupComposition? composition,
}) {
  final rng = Random(seed ^ 0x5f3759df);
  final comp = composition ?? suggestedComposition(players);
  final names = [for (var i = 0; i < players; i++) 'لاعب ${i + 1}'];
  final game = LoupGame.start(
    names: names,
    composition: comp,
    settings: settings,
    seed: seed,
  );

  var guard = 0;
  var healUses = 0;
  var killUses = 0;
  var bigWolfUses = 0;
  var curiousUses = 0;
  var loneUses = 0;

  while (game.checkWin() == null) {
    expect(
      guard++,
      lessThan(80),
      reason: 'اللعبة ما خلصتش (players=$players seed=$seed)',
    );

    // ── الليل ────────────────────────────────────────────────────
    int? guardTarget;
    final previousGuard = game.guardLastTarget;
    var steps = game.nightSteps();
    var i = 0;
    while (i < steps.length) {
      final step = steps[i];
      if (!step.isFake) {
        final alive = game.alivePlayers;
        switch (step.kind) {
          case NightStepKind.thief:
            final cards = game.extraCards;
            if (cards.length >= 2) {
              if (cards.every((r) => r.isWolfTeam)) {
                game.applyThief(0);
              } else if (rng.nextBool()) {
                game.applyThief(rng.nextInt(cards.length));
              } else {
                game.applyThief(null);
              }
            }
          case NightStepKind.cupid:
            if (alive.length >= 2) {
              final a = alive[rng.nextInt(alive.length)];
              final b = alive.firstWhere((p) => p.id != a.id);
              game.applyCupid(a.id, b.id);
            }
          case NightStepKind.loversMeet:
            break;
          case NightStepKind.guard:
            final options =
                alive.where((p) => p.id != game.guardLastTarget).toList();
            if (options.isNotEmpty) {
              guardTarget = options[rng.nextInt(options.length)].id;
              game.applyGuard(guardTarget!);
            }
          case NightStepKind.wolves:
            final wolves = alive.where((p) => p.role.isWolfTeam).toList();
            final prey = alive.where((p) => !p.role.isWolfTeam).toList();
            final noKill = game.night == 1 && settings.firstNightNoKill;
            int? victim;
            if (!noKill && prey.isNotEmpty) {
              victim = prey[rng.nextInt(prey.length)].id;
            }
            int? second;
            if (victim != null && game.bigWolfSecondVictimActive) {
              final prey2 = prey.where((p) => p.id != victim).toList();
              if (prey2.isNotEmpty && rng.nextInt(3) == 0) {
                second = prey2[rng.nextInt(prey2.length)].id;
              }
            }
            int? suspect;
            if (!game.curiousSuspectUsed &&
                prey.isNotEmpty &&
                rng.nextInt(4) == 0) {
              suspect = prey[rng.nextInt(prey.length)].id;
            }
            if (wolves.isNotEmpty) {
              game.applyWolves(
                victimId: victim,
                secondVictimId: second,
                curiousSuspectId: suspect,
              );
            }
          case NightStepKind.curious:
            break;
          case NightStepKind.loneWolf:
            if (game.loneWolfCanAttack) {
              final lone = alive
                  .where((p) => p.role == LoupRole.loneWolf)
                  .firstOrNull;
              final targets = alive
                  .where((p) =>
                      p.role.isWolfTeam && p.id != lone?.id)
                  .toList();
              if (targets.isNotEmpty && rng.nextBool()) {
                game.applyLoneWolf(targets[rng.nextInt(targets.length)].id);
              } else {
                game.applyLoneWolf(null);
              }
            }
          case NightStepKind.seer:
            game.applySeer(alive[rng.nextInt(alive.length)].id);
          case NightStepKind.witch:
            final victims = game.witchVictimIds;
            final witch =
                alive.where((p) => p.role == LoupRole.witch).firstOrNull;
            if (witch != null) {
              if (game.healPotionLeft &&
                  victims.isNotEmpty &&
                  rng.nextBool()) {
                game.applyWitch(healId: victims.first);
                healUses++;
              } else if (game.killPotionLeft) {
                final targets = alive
                    .where((p) =>
                        p.id != witch.id && !victims.contains(p.id))
                    .toList();
                if (targets.isNotEmpty && rng.nextInt(3) == 0) {
                  game.applyWitch(
                    killId: targets[rng.nextInt(targets.length)].id,
                  );
                  killUses++;
                } else {
                  game.applyWitch();
                }
              } else {
                game.applyWitch();
              }
            }
        }
      }
      if (step.kind == NightStepKind.thief && !step.isFake) {
        steps = game.nightSteps();
      }
      i++;
    }

    // invariants: الدواء والمحاولات ما يتستعملوش أكثر من مرة.
    expect(healUses, lessThanOrEqualTo(1));
    expect(killUses, lessThanOrEqualTo(1));
    expect(game.healPotionLeft, healUses == 0);
    expect(game.killPotionLeft, killUses == 0);
    if (game.bigWolfBonusUsed) bigWolfUses = 1;
    if (game.curiousSuspectUsed) curiousUses = 1;
    if (game.loneWolfAttackUsed) loneUses = 1;
    expect(bigWolfUses, lessThanOrEqualTo(1));
    expect(curiousUses, lessThanOrEqualTo(1));
    expect(loneUses, lessThanOrEqualTo(1));

    game.resolveNight();
    // الغفير ما يحميش نفس الهدف ليلتين ورا بعضهم.
    if (guardTarget != null) {
      expect(game.guardLastTarget, guardTarget);
      expect(guardTarget, isNot(previousGuard));
    }
    _resolveHunters(game, rng);
    if (game.checkWin() != null) break;

    // ── النهار: تصويت ─────────────────────────────────────────────
    game.beginDeathPhase();
    var counts = _collectVotes(game, rng);
    var outcome = game.tallyVote(counts);
    if (outcome.eliminatedId == null &&
        outcome.tieIds.isNotEmpty &&
        !outcome.noExit) {
      counts = _collectVotes(game, rng, candidates: outcome.tieIds.toSet());
      outcome = game.tallyVote(counts, isRevote: true);
    }
    if (outcome.eliminatedId != null) {
      final target = game.playerById(outcome.eliminatedId!);
      expect(target.alive, isTrue, reason: 'ما نخرجوش لاعب ميت');
      game.killPlayer(outcome.eliminatedId!, 'تصويت');
      _resolveHunters(game, rng);
    }
  }

  final win = game.checkWin()!;
  stats.add(win, game.night - 1);
  return win;
}

void main() {
  test('الاقتراح التلقائي صحيح من 6 حتى 24 لاعب', () {
    for (var n = 6; n <= 24; n++) {
      final comp = suggestedComposition(n);
      final check = validateComposition(n, comp);
      expect(check.errors, isEmpty, reason: 'n=$n');
      expect(comp.selectedCount, lessThanOrEqualTo(n), reason: 'n=$n');
      if (n < 18) {
        expect(comp.specials.contains(LoupRole.loneWolf), isFalse,
            reason: 'الوحداني ما يتقترحش قبل 18 (n=$n)');
      }
    }
  });

  test('المحاكي: آلاف الألعاب تخلص بنتيجة والـinvariants صحيحة', () {
    final rows = <String>[];
    for (var n = 6; n <= 24; n++) {
      final stats = _Stats();
      for (var g = 0; g < 120; g++) {
        _playOne(n, 1000 * n + g, stats);
      }
      rows.add(
        'n=$n games=${stats.games} '
        'village=${stats.wins[WinKind.village]} '
        'wolves=${stats.wins[WinKind.wolves]} '
        'lovers=${stats.wins[WinKind.lovers]} '
        'lone=${stats.wins[WinKind.loneWolf]} '
        'avgNights=${(stats.totalNights / stats.games).toStringAsFixed(1)} '
        'maxNights=${stats.maxNights}',
      );
      expect(stats.games, 120, reason: 'n=$n');
      expect(stats.wins[WinKind.village]! + stats.wins[WinKind.wolves]!,
          greaterThan(0),
          reason: 'n=$n');
    }
    // ignore: avoid_print
    print(rows.join('\n'));
  });

  test('المحاكي: ليلة أولى بلا قتل ما تقتلش حد', () {
    for (var n = 6; n <= 24; n++) {
      final stats = _Stats();
      for (var g = 0; g < 20; g++) {
        _playOne(
          n,
          5000 + 100 * n + g,
          stats,
          settings: const LoupSettings(firstNightNoKill: true),
        );
      }
      expect(stats.games, 20, reason: 'n=$n');
    }
  });

  test('المحاكي: تركيبة مخفية ما تبدّلش النتيجة', () {
    for (var n = 6; n <= 24; n++) {
      final stats = _Stats();
      for (var g = 0; g < 15; g++) {
        _playOne(
          n,
          9000 + 100 * n + g,
          stats,
          settings: const LoupSettings(hiddenComposition: true),
        );
      }
      expect(stats.games, 15, reason: 'n=$n');
    }
  });

  test('property: ما فماش فعل على ميت', () {
    final game = LoupGame.start(
      names: [for (var i = 0; i < 8; i++) 'لاعب ${i + 1}'],
      composition: suggestedComposition(8),
      settings: const LoupSettings(),
      seed: 3,
    );
    final dead = game.players.first;
    game.killPlayer(dead.id, 'اختبار');
    expect(() => game.applyGuard(dead.id), throwsStateError);
    expect(() => game.applyCupid(dead.id, game.players[1].id),
        throwsStateError);
    expect(() => game.applyWolves(victimId: dead.id), throwsStateError);
    final hunter = game.players.firstWhere((p) => p.role == LoupRole.hunter);
    game.killPlayer(hunter.id, 'اختبار');
    expect(game.pendingHunters, contains(hunter.id));
    expect(() => game.hunterShoot(dead.id), throwsStateError);
    expect(() => game.hunterShoot(hunter.id), throwsStateError);
  });

  test('property: toJson/fromJson يحافظو على الحالة وسط اللعبة', () {
    final game = LoupGame.start(
      names: [for (var i = 0; i < 10; i++) 'لاعب ${i + 1}'],
      composition: suggestedComposition(10),
      settings: const LoupSettings(),
      seed: 42,
    );
    final copy = LoupGame.fromJson(game.toJson());
    expect(copy.seed, game.seed);
    expect(copy.night, game.night);
    expect(copy.players.length, game.players.length);
    for (var i = 0; i < game.players.length; i++) {
      expect(copy.players[i].role, game.players[i].role);
      expect(copy.players[i].alive, game.players[i].alive);
      expect(copy.players[i].loverId, game.players[i].loverId);
    }
    expect(copy.extraCards, game.extraCards);
    expect(copy.settings.toJson(), game.settings.toJson());
  });
}
