import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaada_core/qaada_core.dart';

RoomEngine newRoom() {
  final room = RoomEngine(
    code: '1234',
    hostId: 'p1',
    hostName: 'معتز',
    random: Random(7),
  );
  for (var i = 2; i <= 4; i++) {
    room.join('p$i', 'لاعب$i');
  }
  return room;
}

void main() {
  test('اللوبي: البلاصات والتوكنات والتوقيت يرجّعو', () {
    final room = newRoom()
      ..setVoteTiming('p1', VoteTiming.manual);
    final tokens = {for (final s in room.seats) s.id: s.token};
    final restored = RoomEngine.fromJson(room.toJson(), random: Random(7))!;
    expect(restored.code, room.code);
    expect(restored.hostId, 'p1');
    expect(restored.phase, RoomPhase.lobby);
    expect(restored.voteTiming, VoteTiming.manual);
    expect(restored.seats.length, 4);
    for (final seat in restored.seats) {
      expect(seat.token, tokens[seat.id]);
    }
    // الرجوع بالتوكن يخدم بعد الاسترجاع.
    expect(restored.rejoin(tokens['p3']!, 'x'), 'p3');
    expect(restored.join('p9', 'جديد'), isTrue);
  });

  test('وسط التصويت: الأصوات والكلمة والغريب يرجّعو', () {
    final now = DateTime(2026, 6, 1, 20);
    final room = newRoom();
    expect(room.start('p1', const ['باب'], now), isTrue);
    for (final s in room.seats) {
      room.markReady(s.id, now);
    }
    expect(room.phase, RoomPhase.discuss);
    expect(room.skipDiscussion('p1', now), isTrue);
    expect(room.phase, RoomPhase.vote);
    final alive = room.aliveSeats.map((s) => s.id).toList();
    room.vote(alive[0], alive[1], now);
    room.vote(alive[1], alive[0], now);

    final restored = RoomEngine.fromJson(room.toJson(), random: Random(7))!;
    expect(restored.phase, RoomPhase.vote);
    expect(restored.word, 'باب');
    expect(restored.impostorId, room.impostorId);
    expect(restored.round, room.round);
    expect(restored.seats.length, 4);
    expect(restored.seat(alive[0])!.vote, alive[1]);
    expect(restored.seat(alive[1])!.vote, alive[0]);
    expect(restored.seat(alive[2])!.vote, isNull);
    expect(restored.endsAt, isNotNull);
    // نكمّلو التصويت من بعد الاسترجاع.
    expect(restored.vote(alive[2], alive[0], now), isTrue);
    expect(restored.seat(alive[2])!.vote, alive[0]);
  });

  test('المؤقّت الفايت يعاود ياخذ وقتو؛ والتوقيت اليدوي بلا مؤقّت', () {
    final now = DateTime(2026, 6, 1, 20);
    final room = newRoom();
    room.start('p1', const ['باب'], now);
    final raw = room.toJson()
      ..['endsAt'] =
          now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch;
    final restored = RoomEngine.fromJson(raw, random: Random(7))!;
    expect(restored.phase, RoomPhase.reveal);
    restored.resume(now);
    expect(restored.endsAt!.isAfter(now), isTrue);

    final manual = newRoom()..setVoteTiming('p1', VoteTiming.manual);
    manual.start('p1', const ['باب'], now);
    for (final s in manual.seats) {
      manual.markReady(s.id, now);
    }
    expect(manual.endsAt, isNull);
    manual.resume(now);
    expect(manual.endsAt, isNull);
  });

  test('الغريب ما يشوفش الكلمة، والبقية يشوفوها', () {
    final now = DateTime(2026, 6, 1, 20);
    final room = newRoom();
    room.start('p1', const ['باب'], now);
    final restored = RoomEngine.fromJson(room.toJson(), random: Random(7))!;
    for (final seat in restored.seats) {
      final view = restored.snapshotFor(seat.id, now);
      final you = view['you'] as Map;
      if (seat.id == restored.impostorId) {
        expect(you['word'], isNull);
      } else {
        expect(you['word'], 'باب');
      }
    }
  });

  test('حفظ خايب يرجع null بلا ما يفشل', () {
    expect(RoomEngine.fromJson({}, random: Random(1)), isNull);
    expect(RoomEngine.fromJson({'code': '1'}, random: Random(1)), isNull);
  });
}
