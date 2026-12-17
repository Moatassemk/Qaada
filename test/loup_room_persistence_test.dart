import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaada_core/loup_room.dart';

LoupRoom newRoom({int players = 6}) {
  final room = LoupRoom(
    code: '7321',
    hostId: 'p1',
    hostName: 'معتز',
    random: Random(3),
  );
  for (var i = 2; i <= players; i++) {
    room.join('p$i', 'لاعب$i');
  }
  return room;
}

String? otherAlive(LoupRoom room, String exceptId) {
  for (final s in room.aliveSeats) {
    if (s.id != exceptId) return s.id;
  }
  return null;
}

void answerStep(LoupRoom room, DateTime now) {
  final step = room.currentStep;
  if (step == null) return;
  final actors = room.actorsForStep(step.kind);
  for (final actor in actors) {
    switch (step.kind) {
      case NightStepKind.thief:
        room.act(actor.id, {'step': step.kind.name}, now);
      case NightStepKind.cupid:
        final a = otherAlive(room, actor.id);
        final b =
            room.aliveSeats.firstWhere((s) => s.id != actor.id && s.id != a).id;
        room.act(
          actor.id,
          {'step': step.kind.name, 'a': a, 'b': b},
          now,
        );
      case NightStepKind.guard:
        room.act(actor.id, {'step': step.kind.name, 'target': actor.id}, now);
      case NightStepKind.wolves:
        final target = room.aliveSeats
            .firstWhere((s) => !room.roleOf(s.id)!.isWolfTeam)
            .id;
        room.act(
          actor.id,
          {'step': step.kind.name, 'target': target},
          now,
        );
      case NightStepKind.curious:
        room.act(actor.id, {'step': step.kind.name}, now);
      case NightStepKind.loneWolf:
        room.act(actor.id, {'step': step.kind.name}, now);
      case NightStepKind.seer:
        room.act(
          actor.id,
          {'step': step.kind.name, 'target': otherAlive(room, actor.id)},
          now,
        );
      case NightStepKind.witch:
        room.act(actor.id, {'step': step.kind.name}, now);
      case NightStepKind.loversMeet:
        break;
    }
  }
}

void main() {
  test('اللوبي يرجّع بنفس الكود والبلاصات والتوكنات', () {
    final room = newRoom();
    final tokens = {for (final s in room.seats) s.id: s.token};
    final restored = LoupRoom.fromJson(room.toJson(), random: Random(3));
    expect(restored.code, room.code);
    expect(restored.hostId, room.hostId);
    expect(restored.phase, LoupPhase.lobby);
    expect(restored.seats.length, 6);
    for (final seat in restored.seats) {
      expect(seat.token, tokens[seat.id]);
    }
    expect(restored.game, isNull);
    expect(restored.join('p9', 'جديد'), isTrue);
  });

  test('وسط الليل: الأدوار والخطوة والمؤقّت يرجّعو', () {
    final now = DateTime(2026, 5, 2, 21);
    final room = newRoom();
    expect(room.start('p1', now), isTrue);
    for (final s in room.seats) {
      room.markReady(s.id, now);
    }
    // نجاوبو أول خطوة برك ونوقف وسط الليل.
    answerStep(room, now);
    expect(room.phase, LoupPhase.night);
    final stepBefore = room.currentStep?.kind;
    final roles = {for (final s in room.seats) s.id: room.roleOf(s.id)};
    final night = room.game!.night;
    final stepIndex = room.stepIndex;

    final raw = room.toJson();
    final restored = LoupRoom.fromJson(raw, random: Random(3));

    expect(restored.phase, LoupPhase.night);
    expect(restored.game!.night, night);
    expect(restored.stepIndex, stepIndex);
    expect(restored.currentStep?.kind, stepBefore);
    for (final s in restored.seats) {
      expect(restored.roleOf(s.id), roles[s.id]);
    }
    expect(restored.endsAt, isNotNull);
    // نكمّلو الليل من بعد الاسترجاع.
    var guard = 0;
    while (restored.phase == LoupPhase.night && guard++ < 20) {
      answerStep(restored, now);
      if (restored.phase == LoupPhase.night) {
        restored.tick(now.add(const Duration(seconds: 41)));
      }
    }
    expect(
      restored.phase,
      anyOf(LoupPhase.morning, LoupPhase.hunterShot, LoupPhase.result),
    );
  });

  test('بعد restart: المؤقّت الفايت يتعاود ليه وقت', () {
    final now = DateTime(2026, 5, 2, 21);
    final room = newRoom();
    room.start('p1', now);
    final raw = room.toJson();
    raw['endsAt'] =
        now.subtract(const Duration(minutes: 30)).millisecondsSinceEpoch;
    final restored = LoupRoom.fromJson(raw, random: Random(3));
    expect(restored.phase, LoupPhase.reveal);
    restored.resume(now);
    expect(restored.endsAt!.isAfter(now), isTrue);
  });

  test('الحفظ ما يكشفش الأدوار للكل: الصورة تبقى محمية', () {
    final now = DateTime(2026, 5, 2, 21);
    final room = newRoom();
    room.start('p1', now);
    final restored = LoupRoom.fromJson(room.toJson(), random: Random(3));
    final other = restored.seats[1].id;
    final view = restored.snapshotFor(other, now);
    final players = (view['players'] as List).cast<Map>();
    for (final player in players) {
      expect(player['role'], isNull);
    }
  });
}
