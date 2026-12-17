import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaada_core/loup_engine.dart';
import 'package:qaada_core/loup_room.dart';

LoupRoom newRoom({int players = 6}) {
  final room = LoupRoom(
    code: '1234',
    hostId: 'p1',
    hostName: 'معتز',
    random: Random(7),
  );
  for (var i = 2; i <= players; i++) {
    room.join('p$i', 'لاعب$i');
  }
  return room;
}

/// يخلّي اللاعبين الكل واجدين ويبدا الليل.
void startAndReady(LoupRoom room, DateTime now) {
  expect(room.start('p1', now), isTrue);
  for (final s in room.seats) {
    room.markReady(s.id, now);
  }
}

String? otherAlive(LoupRoom room, String exceptId) {
  for (final s in room.aliveSeats) {
    if (s.id != exceptId) return s.id;
  }
  return null;
}

/// يجاوب على الخطوة الحالية بفعل صالح، ويعوّض النقص بمرور الوقت.
void answerStep(LoupRoom room, DateTime now) {
  final step = room.currentStep;
  if (step == null) return;
  final actors = room.actorsForStep(step.kind);
  switch (step.kind) {
    case NightStepKind.thief:
      for (final a in actors) {
        room.act(a.id, {'step': step.kind.name}, now);
      }
    case NightStepKind.cupid:
      for (final a in actors) {
        final first = otherAlive(room, a.id);
        final second =
            room.aliveSeats.firstWhere((s) => s.id != a.id && s.id != first).id;
        room.act(a.id, {'step': step.kind.name, 'a': first, 'b': second}, now);
      }
    case NightStepKind.guard:
      for (final a in actors) {
        room.act(a.id, {'step': step.kind.name, 'target': a.id}, now);
      }
    case NightStepKind.wolves:
      for (final a in actors) {
        final target = room.aliveSeats
            .firstWhere((s) => !room.roleOf(s.id)!.isWolfTeam)
            .id;
        room.act(a.id, {'step': step.kind.name, 'target': target}, now);
      }
    case NightStepKind.curious:
      for (final a in actors) {
        room.act(a.id, {'step': step.kind.name}, now);
      }
    case NightStepKind.loneWolf:
      for (final a in actors) {
        room.act(a.id, {'step': step.kind.name}, now);
      }
    case NightStepKind.seer:
      for (final a in actors) {
        room.act(
          a.id,
          {'step': step.kind.name, 'target': otherAlive(room, a.id)},
          now,
        );
      }
    case NightStepKind.witch:
      for (final a in actors) {
        room.act(a.id, {'step': step.kind.name}, now);
      }
    case NightStepKind.loversMeet:
      break;
  }
}

void playNight(LoupRoom room, DateTime now) {
  var guard = 0;
  while (room.phase == LoupPhase.night && guard++ < 30) {
    answerStep(room, now);
    if (room.phase == LoupPhase.night) {
      final step = room.currentStep;
      if (step != null) answerStep(room, now);
    }
    if (room.phase == LoupPhase.night) {
      room.tick(now.add(const Duration(seconds: 41)));
    }
  }
}

void main() {
  test('الغرفة تحتاج 6 لاعبين وصاحبها برك يبدا', () {
    final room = LoupRoom(
      code: '1111',
      hostId: 'p1',
      hostName: 'معتز',
      random: Random(1),
    );
    room.join('p2', 'ثاني');
    room.join('p3', 'ثالث');
    final now = DateTime(2026, 1, 1, 20);
    expect(room.canStart, isFalse);
    expect(room.start('p1', now), isFalse);

    final full = newRoom();
    expect(full.canStart, isTrue);
    expect(full.start('p2', now), isFalse);
    expect(full.start('p1', now), isTrue);
    expect(full.phase, LoupPhase.reveal);
    expect(full.game!.players.length, 6);
  });

  test('الأدوار ما تتكشّفش للاعبين الآخرين', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom();
    startAndReady(room, now);
    final seer =
        room.seats.firstWhere((s) => room.roleOf(s.id)!.name == 'seer');
    final other = room.seats.firstWhere((s) => s.id != seer.id);
    final seerView = room.snapshotFor(seer.id, now);
    final otherView = room.snapshotFor(other.id, now);
    expect(seerView['you']['role'], 'seer');
    expect(otherView['you']['role'], isNot('seer'));
    for (final player in otherView['players'] as List) {
      expect((player as Map)['role'], isNull);
    }
    expect((otherView['step'] as Map?)?['actors'], isNull);
    expect(otherView.containsKey('bigWolfActive'), isFalse);
  });

  test('الليل يتصوّب والصيّاد ياخذ دوره بعد الليل', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom();
    startAndReady(room, now);
    playNight(room, now);
    expect(
      room.phase,
      anyOf(LoupPhase.morning, LoupPhase.hunterShot, LoupPhase.result),
    );
    expect(room.game!.night, 2);
    final deaths = room.snapshotFor('p1', now)['deaths'] as List;
    expect(deaths.length, greaterThanOrEqualTo(1));
  });

  test('التصويت يخرّج لاعب والنقاش يمشي للّيل الجاي', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom();
    startAndReady(room, now);
    playNight(room, now);
    var clock = now.add(const Duration(minutes: 5));
    var guard = 0;
    while (room.phase != LoupPhase.vote && guard++ < 10) {
      if (room.phase == LoupPhase.hunterShot) {
        room.hunterShoot(room.seats[room.hunterShooterId ?? 0].id, null, clock);
      }
      if (room.phase == LoupPhase.result) return;
      room.tick(clock);
      clock = clock.add(const Duration(minutes: 4));
    }
    expect(room.phase, LoupPhase.vote);
    final alive = room.aliveSeats;
    for (final s in alive) {
      final target = alive.firstWhere((o) => o.id != s.id).id;
      room.vote(s.id, target, now);
    }
    expect(
      room.phase,
      anyOf(
        LoupPhase.tally,
        LoupPhase.vote,
        LoupPhase.hunterShot,
        LoupPhase.result,
        LoupPhase.morning,
      ),
    );
    if (room.phase == LoupPhase.tally) {
      room.tick(now.add(const Duration(seconds: 9)));
      expect(room.phase, LoupPhase.night);
      // العدّاد يزيد كي تتحلّ الليلة: الليلة الثانية جارية توّا.
      expect(room.game!.night, 2);
    }
  });

  test('الرجوع بالتوكن يرجع نفس البلاصة', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom();
    final seat = room.seat('p3')!;
    expect(room.markOffline('p3', now), isTrue);
    expect(room.rejoin('', 'اسم غالط'), isNull);
    expect(room.rejoin(seat.token, 'لاعب3'), 'p3');
    expect(room.seat('p3')!.online, isTrue);
  });

  test('الشوّافة تشوف النتيجة وحدها', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom();
    startAndReady(room, now);
    final seer =
        room.seats.firstWhere((s) => room.roleOf(s.id)!.name == 'seer');
    final other = room.seats.firstWhere((s) => s.id != seer.id);
    final target = otherAlive(room, seer.id)!;
    // نمشيو خطوة بخطوة لين الشوّافة.
    var guard = 0;
    while (room.currentStep?.kind.name != 'seer' && guard++ < 20) {
      final before = room.currentStep;
      answerStep(room, now);
      // خطوة صامتة: تكمّل بمرور مهلتها برك.
      if (room.currentStep == before) {
        room.tick(now.add(const Duration(seconds: 41)));
      }
    }
    if (room.currentStep?.kind.name == 'seer') {
      room.act(seer.id, {'step': 'seer', 'target': target}, now);
      final mine = room.snapshotFor(seer.id, now)['you'] as Map;
      expect((mine['seerSeen'] as List).length, 1);
      final theirs = room.snapshotFor(other.id, now)['you'] as Map;
      expect((theirs['seerSeen'] as List), isEmpty);
    }
  });

  test('الفضولية الميتة ما تبانش للذياب كفضولية حيّة', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom(players: 12);
    startAndReady(room, now);
    final g = room.game!;
    final curiousIndex =
        g.players.indexWhere((p) => p.role == LoupRole.curious);
    expect(curiousIndex, greaterThanOrEqualTo(0));
    final wolfIndex = g.players.indexWhere((p) => p.role.isWolfTeam);
    expect(wolfIndex, greaterThanOrEqualTo(0));
    final wolfId = room.seats[wolfIndex].id;
    var mine = room.snapshotFor(wolfId, now)['you'] as Map;
    expect(mine['curiousActive'], isTrue);
    g.killPlayer(curiousIndex, 'x');
    mine = room.snapshotFor(wolfId, now)['you'] as Map;
    expect(mine['curiousActive'], isFalse);
  });

  test('ليلة أولى بلا قتل أونلاين: لا ضحية والتخمين يخدم', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom(players: 16);
    expect(room.start('p1', now), isTrue);
    room.game = LoupGame.start(
      names: [for (final s in room.seats) s.name],
      composition: room.composition,
      settings: const LoupSettings(
        revealOnDeath: true,
        sound: false,
        firstNightNoKill: true,
      ),
      random: Random(11),
    );
    for (final s in room.seats) {
      room.markReady(s.id, now);
    }
    expect(room.phase, LoupPhase.night);
    var guard = 0;
    while (room.currentStep?.kind != NightStepKind.wolves && guard++ < 30) {
      final before = room.currentStep;
      answerStep(room, now);
      if (room.phase == LoupPhase.night && room.currentStep == before) {
        room.tick(now.add(const Duration(seconds: 41)));
      }
    }
    expect(room.currentStep?.kind, NightStepKind.wolves);
    final wolfSeat =
        room.seats.firstWhere((s) => room.roleOf(s.id) == LoupRole.wolf);
    final bigWolfSeat =
        room.seats.firstWhere((s) => room.roleOf(s.id) == LoupRole.bigWolf);
    final neighborSeat =
        room.seats.firstWhere((s) => room.roleOf(s.id) == LoupRole.neighbor);
    final wolfYou = room.snapshotFor(wolfSeat.id, now)['you'] as Map;
    final bigWolfYou = room.snapshotFor(bigWolfSeat.id, now)['you'] as Map;
    expect(wolfYou['noPackAttackTonight'], isTrue);
    expect(bigWolfYou['noPackAttackTonight'], isTrue);
    expect(bigWolfYou['bigWolfActive'], isFalse);
    final villager = room.seats.firstWhere(
      (s) => s.id != neighborSeat.id && !room.roleOf(s.id)!.isWolfTeam,
    );
    final villagerYou = room.snapshotFor(villager.id, now)['you'] as Map;
    expect(villagerYou.containsKey('noPackAttackTonight'), isFalse);
    var first = true;
    for (final w in room.actorsForStep(NightStepKind.wolves)) {
      expect(
        room.act(
            w.id,
            {
              'step': 'wolves',
              if (first) 'suspect': neighborSeat.id,
            },
            now),
        isTrue,
      );
      first = false;
    }
    final g = room.game!;
    expect(g.curiousSuspectUsed, isTrue);
    expect(g.witchVictimIds, isEmpty);
    expect(g.bigWolfBonusUsed, isFalse);
    guard = 0;
    while (room.phase == LoupPhase.night && guard++ < 30) {
      final before = room.currentStep;
      answerStep(room, now);
      if (room.phase == LoupPhase.night && room.currentStep == before) {
        room.tick(now.add(const Duration(seconds: 41)));
      }
    }
    expect(room.phase, LoupPhase.morning);
    expect(room.game!.night, 2);
    expect(room.game!.players.where((p) => !p.alive), isEmpty);
  });

  test('التركيبة أونلاين فيها المختار والغشيم', () {
    final room = newRoom(players: 6);
    expect(room.composition.specials,
        containsAll([LoupRole.mayor, LoupRole.idiot]));
    final now = DateTime(2026, 1, 1, 20);
    expect(room.start('p1', now), isTrue);
    final roles = room.game!.players.map((p) => p.role).toSet();
    expect(roles, containsAll([LoupRole.mayor, LoupRole.idiot]));
    expect(room.game!.composition.specials,
        containsAll([LoupRole.mayor, LoupRole.idiot]));
  });
}
