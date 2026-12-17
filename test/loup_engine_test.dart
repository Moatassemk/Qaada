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
      expect(suggestedComposition(6).wolves, 2);
      expect(suggestedComposition(6).neighborsFor(6), 3);
      expect(suggestedComposition(7).specials, contains(LoupRole.guard));
      expect(suggestedComposition(8).wolves, 2);
      expect(suggestedComposition(8).neighborsFor(8), 3);
      expect(suggestedComposition(10).wolves, 3);
      expect(
          suggestedComposition(10).specials, isNot(contains(LoupRole.bigWolf)));
      expect(suggestedComposition(10).neighborsFor(10), 2);
      expect(suggestedComposition(12).specials, contains(LoupRole.curious));
      expect(
          suggestedComposition(12).specials, isNot(contains(LoupRole.sheep)));
      expect(suggestedComposition(14).wolves, 4);
      expect(suggestedComposition(14).specials,
          containsAll([LoupRole.curious, LoupRole.sheep]));
      expect(
          suggestedComposition(14).specials, isNot(contains(LoupRole.thief)));
      expect(suggestedComposition(14).neighborsFor(14), 3);
      expect(suggestedComposition(16).specials,
          containsAll([LoupRole.thief, LoupRole.bigWolf]));
      expect(suggestedComposition(18).specials, contains(LoupRole.loneWolf));
      expect(suggestedComposition(18).neighborsFor(18), 5);
      for (var n = 6; n <= 24; n++) {
        expect(suggestedComposition(n).neighborsFor(n), greaterThanOrEqualTo(0),
            reason: 'عدد $n');
        expect(validateComposition(n, suggestedComposition(n)).errors, isEmpty);
      }
    });

    test('تركيبة أونلاين تزيد المختار والغشيم بلا ما تخلّي بلا جيران', () {
      for (final n in [6, 7, 8, 11, 12, 14, 16, 18, 24]) {
        final c = onlineComposition(n);
        expect(c.specials, contains(LoupRole.mayor), reason: 'عدد $n');
        expect(c.specials, contains(LoupRole.idiot), reason: 'عدد $n');
        expect(c.neighborsFor(n), greaterThanOrEqualTo(1), reason: 'عدد $n');
      }
      // 9 و10: التركيبة الأصلية ضيّقة، يدخل المختار برك.
      expect(onlineComposition(9).specials, contains(LoupRole.mayor));
      expect(onlineComposition(9).specials, isNot(contains(LoupRole.idiot)));
      expect(onlineComposition(10).specials, contains(LoupRole.mayor));
      expect(onlineComposition(10).specials, isNot(contains(LoupRole.idiot)));
      for (var n = 6; n <= 24; n++) {
        expect(validateComposition(n, onlineComposition(n)).errors, isEmpty,
            reason: 'عدد $n');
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
              wolves: 1, specials: {LoupRole.loneWolf, LoupRole.seer}));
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

    test('الوحداني يقتل ذيب برك من الليلة الثانية، والغفير يحمي منو', () {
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
      expect(() => g.applyLoneWolf(3), throwsStateError); // الليلة الأولى
      g.night = 2;
      expect(() => g.applyLoneWolf(3), throwsStateError); // موش ذيب
      g.applyGuard(1);
      g.applyWolves(victimId: 4);
      g.applyLoneWolf(1);
      g.resolveNight();
      expect(g.players[1].alive, isTrue); // الغفير حمى الذيب
      expect(g.loneWolfAttackUsed, isTrue);
      expect(() => g.applyLoneWolf(1), throwsStateError); // المحاولة تحرقت
    });

    test('الوحداني يقتل ذيب كان ما تحماش', () {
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
      g.night = 2;
      g.applyWolves(victimId: 4);
      g.applyLoneWolf(1);
      g.resolveNight();
      expect(g.players[1].alive, isFalse);
      expect(g.loneWolfAttackUsed, isTrue);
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

    test('ليلة أولى بدون قتل: قدرة كبير الذياب ما تتحرقش والتخمين يخدم', () {
      final g = gameWithRoles(
        [
          LoupRole.bigWolf,
          LoupRole.wolf,
          LoupRole.curious,
          LoupRole.guard,
          LoupRole.neighbor,
          LoupRole.neighbor,
          LoupRole.neighbor,
          LoupRole.neighbor,
        ],
        settings: const LoupSettings(firstNightNoKill: true),
      );
      expect(g.bigWolfSecondVictimActive, isFalse);
      g.applyWolves(victimId: 4, secondVictimId: 5, curiousSuspectId: 2);
      expect(g.witchVictimIds, isEmpty);
      expect(g.curiousSuspectUsed, isTrue);
      g.resolveNight();
      expect(g.players[2].alive, isFalse); // التخمين قتلها رغم بلا قتل
      expect(g.players[4].alive, isTrue);
      expect(g.players[5].alive, isTrue);
      expect(g.bigWolfBonusUsed, isFalse);
      expect(g.night, 2);
      expect(g.bigWolfSecondVictimActive, isTrue);
      g.applyWolves(victimId: 4, secondVictimId: 5);
      expect(g.witchVictimIds, [4, 5]);
      expect(g.bigWolfBonusUsed, isTrue);
      g.resolveNight();
      expect(g.players[4].alive, isFalse);
      expect(g.players[5].alive, isFalse);
    });

    test('كبير الذياب: كان مات ذيب قبل الاستعمال القدرة تضيع', () {
      final g = gameWithRoles([
        LoupRole.bigWolf,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      expect(g.bigWolfSecondVictimActive, isTrue);
      g.killPlayer(1, 'تصويت');
      expect(g.bigWolfSecondVictimActive, isFalse);
      g.applyWolves(victimId: 2, secondVictimId: 3);
      expect(g.witchVictimIds, [2]);
      expect(g.bigWolfBonusUsed, isFalse);
    });

    test('الذياب: الضحية حيّة وموش من فريقهم والثانية مختلفة', () {
      final g = gameWithRoles([
        LoupRole.bigWolf,
        LoupRole.wolf,
        LoupRole.curious,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      expect(() => g.applyWolves(victimId: 1), throwsStateError);
      expect(() => g.applyWolves(victimId: 2, secondVictimId: 2),
          throwsStateError);
      expect(() => g.applyWolves(victimId: 2, secondVictimId: 0),
          throwsStateError);
      expect(() => g.applyWolves(victimId: 2, curiousSuspectId: 0),
          throwsStateError);
      g.killPlayer(3, 'x');
      expect(() => g.applyWolves(victimId: 3), throwsStateError);
      expect(() => g.applyWolves(victimId: 2, curiousSuspectId: 3),
          throwsStateError);
      expect(g.witchVictimIds, isEmpty);
      expect(g.curiousSuspectUsed, isFalse);
      expect(g.bigWolfBonusUsed, isFalse);
    });

    test('الحرامي كي يبدّل لدور بعدو: الخطوة تتنفّذ في نفس الليلة', () {
      final g = gameWithRoles(
        [
          LoupRole.thief,
          LoupRole.cupid,
          LoupRole.wolf,
          LoupRole.neighbor,
          LoupRole.neighbor,
          LoupRole.neighbor,
        ],
        extra: [LoupRole.cupid, LoupRole.neighbor],
      );
      g.applyThief(0);
      final steps = g.nightSteps();
      expect(steps.first.kind, NightStepKind.thief);
      final cupidStep = steps.firstWhere(
        (s) => s.kind == NightStepKind.cupid,
      );
      expect(cupidStep.isFake, isFalse);
    });

    test('الوحداني كي يمرّر ما يخسرش المحاولة', () {
      final g = gameWithRoles([
        LoupRole.loneWolf,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.night = 2;
      g.applyLoneWolf(null);
      expect(g.loneWolfAttackUsed, isFalse);
      expect(g.loneWolfCanAttack, isTrue);
    });
  });

  group('سلسلة الموت', () {
    test('الصيّاد ما يضربش روحو ولا لاعب ميت، وينجّم يمرّر', () {
      final g = gameWithRoles([
        LoupRole.hunter,
        LoupRole.wolf,
        LoupRole.seer,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.killPlayer(0, 'تصويت');
      expect(g.pendingHunters, [0]);
      expect(() => g.hunterShoot(0), throwsStateError);
      g.killPlayer(3, 'x');
      expect(() => g.hunterShoot(3), throwsStateError);
      expect(g.pendingHunters, [0]); // المحاولة الغالطة ما تحرقش الطلقة
      g.hunterPass();
      expect(g.pendingHunters, isEmpty);
      expect(g.deathChainComplete, isTrue);
    });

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
    test('تعادل مع الوحداني بلا محاولة قتل: الوحداني يخرج', () {
      final g = gameWithRoles([
        LoupRole.loneWolf,
        LoupRole.wolf,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
        LoupRole.neighbor,
      ]);
      g.night = 2;
      g.applyLoneWolf(1); // يتحرق المحاولة الوحيدة
      for (final id in [1, 2, 3, 4]) {
        g.killPlayer(id, 'x');
      }
      // حيّين: الوحداني (0) وجار (5)
      expect(g.checkWin(), isNull);
      final first = g.tallyVote({0: 2, 5: 2});
      expect(first.eliminatedId, isNull);
      final revote = g.tallyVote({0: 2, 5: 2}, isRevote: true);
      expect(revote.eliminatedId, 0);
      expect(revote.noExit, isFalse);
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
      // حيّين: ذيب + وحداني + شوّافة => 1 < 2، مازال
      expect(g.checkWin(), isNull);
      g.killPlayer(2, 'x');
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
