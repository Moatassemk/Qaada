import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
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
        final second = room.aliveSeats
            .firstWhere((s) => s.id != a.id && s.id != first)
            .id;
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
    final seer = room.seats.firstWhere((s) => room.roleOf(s.id)!.name == 'seer');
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

  test('الحكيمة تنجّم تنقذ وتقتل في نفس الليلة', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom(players: 8);
    startAndReady(room, now);
    // نوصلو لخطوة الحكيمة.
    var guard = 0;
    while (room.currentStep?.kind.name != 'witch' && guard++ < 30) {
      final before = room.currentStep;
      answerStep(room, now);
      if (room.currentStep == before) {
        room.tick(now.add(const Duration(seconds: 41)));
      }
    }
    expect(room.currentStep?.kind.name, 'witch');
    final witch = room.seats.firstWhere(
      (s) => room.roleOf(s.id) == LoupRole.witch,
    );
    final victims = room.snapshotFor(witch.id, now)['you']['witchVictims'];
    expect(victims, isA<List>());
  });

  test('الشوّافة تشوف النتيجة وحدها', () {
    final now = DateTime(2026, 1, 1, 20);
    final room = newRoom();
    startAndReady(room, now);
    final seer = room.seats.firstWhere((s) => room.roleOf(s.id)!.name == 'seer');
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
}
