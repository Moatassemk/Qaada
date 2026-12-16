import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaada/loup/loup_engine.dart';

LoupGame gameWithRoles(List<LoupRole> roles,
    {LoupSettings settings = const LoupSettings(), List<LoupRole>? extra}) {
  // نبنيو لعبة بأدوار معروفة: نخلطو بذرة ثابتة ونبدّلو الأدوار يدوياً.
  final names = [for (var i = 0; i < roles.length; i++) 'لاعب$i'];
  final specials =
      roles.where((r) => r != LoupRole.neighbor && r != LoupRole.wolf).toSet();
  final wolves = roles.where((r) => r == LoupRole.wolf).length;
  final game = LoupGame.start(
    names: names,
    composition: LoupComposition(
        wolves:
            wolves == 0 && !specials.contains(LoupRole.bigWolf) ? 1 : wolves,
        specials: specials),
    settings: settings,
    random: Random(7),
  );
  for (var i = 0; i < roles.length; i++) {
    game.players[i].role = roles[i];
    game.players[i].alive = true;
    game.players[i].loverId = null;
  }
  if (extra != null) {
    game.extraCards
      ..clear()
      ..addAll(extra);
  }
  return game;
}

void main() {
  group('الاقتراح التلقائي (القسم 11)', () {
    test('جدول الأعداد', () {
      expect(suggestedComposition(6).wolves, 1);
      expect(suggestedComposition(6).neighborsFor(6), 3);
      expect(suggestedComposition(7).neighborsFor(7), 4);
      expect(suggestedComposition(8).wolves, 2);
      expect(suggestedComposition(8).neighborsFor(8), 2);
      expect(suggestedComposition(10).specials, contains(LoupRole.bigWolf));
      expect(suggestedComposition(10).neighborsFor(10), 2);
      expect(suggestedComposition(12).specials,
          containsAll([LoupRole.curious, LoupRole.sheep]));
      expect(suggestedComposition(14).wolves, 3);
      expect(suggestedComposition(14).specials, contains(LoupRole.thief));
      expect(suggestedComposition(14).neighborsFor(14), 2);
      expect(suggestedComposition(18).specials, contains(LoupRole.loneWolf));
      expect(suggestedComposition(18).neighborsFor(18), 5);
      for (var n = 6; n <= 18; n++) {
        expect(suggestedComposition(n).neighborsFor(n), greaterThanOrEqualTo(0),
            reason: 'عدد $n');
        expect(validateComposition(n, suggestedComposition(n)).errors, isEmpty);
      }
    });
  });

  group('التثبّت (القسم 12)', () {
    test('ما فماش ذيب يمنع', () {
      final r = validateComposition(
          8, const LoupComposition(wolves: 0, specials: {LoupRole.seer}));
      expect(r.errors, isNotEmpty);
    });
    test('أدوار أكثر من اللاعبين يمنع', () {
      final r = validateComposition(
          6,
          const LoupComposition(wolves: 3, specials: {
            LoupRole.seer,
            LoupRole.witch,
            LoupRole.hunter,
            LoupRole.cupid,
          }));
      expect(r.errors, isNotEmpty);
    });
    test('تنبيهات ما تمنعش', () {
      final r = validateComposition(
          8,
          const LoupComposition(
              wolves: 0, specials: {LoupRole.bigWolf, LoupRole.seer}));
      expect(r.errors, isEmpty);
      expect(r.warnings, isNotEmpty);
    });
  });

  group('الحرامي', () {
    test('كارتين ذياب: لازم ياخذ ذيب', () {
      final g = gameWithRoles(
        [
          LoupRole.thief,
          LoupRole.wolf,
          LoupRole.seer,
          LoupRole.neighbor,
          LoupRole.neighbor,
          LoupRole.neighbor
        ],
        extra: [LoupRole.wolf, LoupRole.bigWolf],
      );
      expect(() => g.applyThief(null), throwsStateError);
      g.applyThief(1);
      expect(g.players[0].role, LoupRole.bigWolf);
    });
    test('يبدّل ولا يخلّي', () {
      final g = gameWithRoles(
        [
          LoupRole.thief,
          LoupRole.wolf,
          LoupRole.seer,
          LoupRole.neighbor,
          LoupRole.neighbor,
          LoupRole.neighbor
        ],
        extra: [LoupRole.hunter, LoupRole.neighbor],
      );
      g.applyThief(null);
      expect(g.players[0].role, LoupRole.thief);
    });
    test('الحرامي يبدا جار من أهل الحومة', () {
      expect(LoupRole.thief.team, LoupTeam.village);
      expect(LoupRole.thief.teamTitle, 'أهل الحومة');
    });
    test('كان بدّل بذيب: يولي من الذياب وضحية الليلة', () {
      final g = gameWithRoles(
        [
          LoupRole.thief,
          LoupRole.wolf,
          LoupRole.seer,
          LoupRole.neighbor,
          LoupRole.neighbor,
          LoupRole.neighbor
        ],
        extra: [LoupRole.wolf, LoupRole.neighbor],
      );
      g.applyWolves(victimId: 3);
      g.applyThief(0);
      expect(g.players[0].role, LoupRole.wolf);
      expect(g.players[0].role.team, LoupTeam.wolves);
      expect(g.wolfTeamAlive().map((p) => p.id), contains(0));
      expect(g.witchVictimIds, [0]);
    });
  });

  group('الليل', () {
    test('الغفير ما يحميش نفس الواحد مرتين، وينجّم يحمي روحو', () {
      final g = gameWithRoles([
        LoupRole.guard,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.applyGuard(0);
      g.applyWolves(victimId: 0);
      expect(g.resolveNight(), isEmpty);
      expect(() => g.applyGuard(0), throwsStateError);
      g.applyGuard(2);
    });

    test('كبير الذياب: ضحية ثانية لين يموت أول ذيب', () {
      final g = gameWithRoles([
        LoupRole.bigWolf,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.witch,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      expect(g.bigWolfSecondVictimActive, isTrue);
      g.applyWolves(victimId: 4, secondVictimId: 5);
      expect(g.witchVictimIds, [4, 5]);
      g.resolveNight();
      expect(g.players[4].alive, isFalse);
      expect(g.players[5].alive, isFalse);
      g.killPlayer(1, 'تصويت');
      expect(g.bigWolfSecondVictimActive, isFalse);
    });

    test('الحكيمة: كل دواء مرة، وتنقذ روحها', () {
      final g = gameWithRoles([
        LoupRole.witch,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.applyWolves(victimId: 0);
      expect(g.witchVictimIds, [0]);
      g.applyWitch(healId: 0);
      expect(g.resolveNight(), isEmpty);
      expect(() => g.applyWitch(healId: 0), throwsStateError);
      g.applyWitch(killId: 1);
      expect(() => g.applyWitch(killId: 2), throwsStateError);
    });

    test('الشوّافة تشوف الدور الحقيقي', () {
      final g = gameWithRoles([
        LoupRole.seer,
        LoupRole.wolf,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      expect(g.applySeer(1), LoupRole.wolf);
    });

    test('الفضولية: كان سمّاوها صح تموت، مرة وحدة برك', () {
      final g = gameWithRoles([
        LoupRole.curious,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.applyWolves(victimId: 3, curiousSuspectId: 0);
      g.resolveNight();
      expect(g.players[0].alive, isFalse);
      expect(g.curiousSuspectUsed, isTrue);
    });

    test('الوحداني يقتل ذيب برك، والغفير ما يحميهش', () {
      final g = gameWithRoles([
        LoupRole.loneWolf,
        LoupRole.wolf,
        LoupRole.guard,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      expect(() => g.applyLoneWolf(3), throwsStateError);
      g.applyGuard(1);
      g.applyWolves(victimId: 4);
      g.applyLoneWolf(1);
      g.resolveNight();
      expect(g.players[1].alive, isFalse);
    });

    test('ليلة أولى بدون قتل', () {
      final g = gameWithRoles(
        [
          LoupRole.wolf,
          LoupRole.seer,
          LoupRole.witch,
          LoupRole.neighbor,
          LoupRole.neighbor,
          LoupRole.neighbor
        ],
        settings: const LoupSettings(firstNightNoKill: true),
      );
      g.applyWolves(victimId: 3);
      expect(g.resolveNight(), isEmpty);
      expect(g.night, 2);
    });
  });

  group('سلسلة الموت', () {
    test('الصيّاد يضرب، والعاشق يموت من الحزن، بتكرار', () {
      final g = gameWithRoles([
        LoupRole.hunter,
        LoupRole.wolf,
        LoupRole.cupid,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.applyCupid(3, 4);
      g.killPlayer(0, 'تصويت');
      expect(g.pendingHunters, [0]);
      g.hunterShoot(3);
      expect(g.players[3].alive, isFalse);
      expect(g.players[4].alive, isFalse); // العاشق
      expect(g.deathChainComplete, isTrue);
    });
  });

  group('التصويت', () {
    test('تعادل مع كبش: الكبش يخرج', () {
      final g = gameWithRoles([
        LoupRole.sheep,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      final o = g.tallyVote({2: 2, 3: 2, 4: 1});
      expect(o.sheepExit, isTrue);
      expect(o.eliminatedId, 0);
    });
    test('تعادل بلا كبش: إعادة، وبعدها حتى حد', () {
      final g = gameWithRoles([
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.witch,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      final o = g.tallyVote({1: 2, 2: 2});
      expect(o.tieIds, containsAll([1, 2]));
      expect(o.eliminatedId, isNull);
      final o2 = g.tallyVote({1: 2, 2: 2}, isRevote: true);
      expect(o2.noExit, isTrue);
    });
  });

  group('نصوص الأدوار بالدارجة', () {
    test('ما فماش ملاحظات تطوير في نص اللاعب', () {
      for (final role in LoupRole.values) {
        final text = '${role.ability} ${role.tagline} ${role.teamTitle}';
        expect(text, isNot(contains('يلزم')));
        expect(text, isNot(contains('توضّح')));
        expect(text, isNot(contains('الحالية')));
        expect(text, isNot(contains('يُستعمل')));
        expect(text, isNot(contains('لاعباً')));
      }
    });
    test('أسماء وظيفية فيها معنى برك', () {
      expect(LoupRole.seer.jobTitle, 'كاشفة الأدوار');
      expect(LoupRole.witch.jobTitle, 'صاحبة الدوا');
      expect(LoupRole.guard.jobTitle, '');
      expect(LoupRole.curious.jobTitle, '');
    });
  });

  group('الربح', () {
    test('الحومة تربح كي يموتو الذياب والوحداني', () {
      final g = gameWithRoles([
        LoupRole.loneWolf,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.killPlayer(1, 'x');
      expect(g.checkWin(), isNull); // الوحداني مازال حي
      g.killPlayer(0, 'x');
      expect(g.checkWin(), WinKind.village);
    });
    test('الذياب يربحو كي يساويو الباقيين، والوحداني مع الباقيين', () {
      final g = gameWithRoles([
        LoupRole.wolf,
        LoupRole.loneWolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.killPlayer(3, 'x');
      g.killPlayer(4, 'x');
      g.killPlayer(5, 'x');
      // 3 أحياء: ذيب + وحداني + شوّافة => ذيب واحد < 2، مازال.
      expect(g.checkWin(), isNull);
      g.killPlayer(2, 'x');
      // ذيب + وحداني: ذيب واحد = واحد من الباقيين => ربحو.
      expect(g.checkWin(), WinKind.wolves);
    });
    test('العشّاق من فريقين يربحو كان بقاو وحدهم', () {
      final g = gameWithRoles([
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.cupid,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.applyCupid(0, 1);
      for (final id in [2, 3, 4, 5]) {
        g.killPlayer(id, 'x');
      }
      expect(g.checkWin(), WinKind.lovers);
    });
    test('الوحداني يربح كان بقى وحدو', () {
      final g = gameWithRoles([
        LoupRole.loneWolf,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      for (final id in [1, 2, 3, 4, 5]) {
        g.killPlayer(id, 'x');
      }
      expect(g.checkWin(), WinKind.loneWolf);
    });
    test('الذياب يربحو بأغلبية حتى والوحداني حي', () {
      final g = gameWithRoles([
        LoupRole.loneWolf,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.killPlayer(3, 'x');
      g.killPlayer(4, 'x');
      g.killPlayer(5, 'x');
      // 3 أحياء: ذيب + وحداني + شوّافة => 1 < 2.
      expect(g.wolfMajorityReached, isFalse);
      g.killPlayer(2, 'x');
      expect(g.wolfMajorityReached, isTrue);
      expect(g.checkWin(), WinKind.wolves);
    });
    test('العشّاق آخر زوز يربحو قبل الذياب', () {
      final g = gameWithRoles([
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.cupid,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.applyCupid(0, 1);
      for (final id in [2, 3, 4, 5]) {
        g.killPlayer(id, 'x');
      }
      expect(g.loversAloneWin, isTrue);
      expect(g.checkWin(), WinKind.lovers);
    });
  });

  group('التركيبة المخفية والنداءات الوهمية', () {
    test('معلنة: الغايب ما يتناداش؛ مخفية: يتنادى صامت', () {
      final roles = [
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.witch,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ];
      final announced = gameWithRoles(roles);
      expect(announced.nightSteps().map((s) => s.kind),
          isNot(contains(NightStepKind.guard)));
      final hidden = gameWithRoles(roles,
          settings: const LoupSettings(hiddenComposition: true));
      final guardStep =
          hidden.nightSteps().firstWhere((s) => s.kind == NightStepKind.guard);
      expect(guardStep.isFake, isTrue);
      expect(guardStep.fakeWaitSeconds, inInclusiveRange(4, 10));
    });
    test('الدور الميت يتنادى صامت', () {
      final g = gameWithRoles([
        LoupRole.guard,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.killPlayer(0, 'x');
      final step =
          g.nightSteps().firstWhere((s) => s.kind == NightStepKind.guard);
      expect(step.isFake, isTrue);
    });
    test('ترتيب الليل: حرامي، خطّابة، غفير، ذياب، شوّافة، حكيمة', () {
      final g = gameWithRoles([
        LoupRole.thief,
        LoupRole.cupid,
        LoupRole.guard,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.witch,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ], extra: [
        LoupRole.neighbor,
        LoupRole.hunter
      ]);
      expect(g.nightSteps().map((s) => s.kind).toList(), [
        NightStepKind.thief,
        NightStepKind.cupid,
        NightStepKind.loversMeet,
        NightStepKind.guard,
        NightStepKind.wolves,
        NightStepKind.seer,
        NightStepKind.witch,
      ]);
    });
  });
}
