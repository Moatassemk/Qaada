import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaada_core/room_engine.dart';

const words = ['كسكسي', 'بحر', 'عرس'];

RoomEngine makeRoom({int players = 3}) {
  final room = RoomEngine(
    code: '1234',
    hostId: 'p1',
    hostName: 'الأول',
    random: Random(7),
  );
  for (var i = 2; i <= players; i++) {
    room.join('p$i', 'لاعب $i');
  }
  return room;
}

Map<String, dynamic> you(Map<String, dynamic> snapshot) =>
    snapshot['you'] as Map<String, dynamic>;

RoomEngine toVote(DateTime t0) {
  final room = makeRoom();
  room.start('p1', words, t0);
  for (final s in room.seats) {
    room.markReady(s.id, t0);
  }
  room.tick(room.endsAt!);
  return room;
}

void main() {
  final t0 = DateTime(2026, 1, 1, 20);

  test('البداية: لاعب واحد ما يعرفش الكلمة والباقي عندهم الكلمة', () {
    final room = makeRoom();
    expect(room.start('p1', words, t0), isTrue);
    expect(room.phase, RoomPhase.reveal);
    final snapshots = [for (final s in room.seats) room.snapshotFor(s.id, t0)];
    final impostors =
        snapshots.where((s) => you(s)['role'] == 'impostor').toList();
    expect(impostors.length, 1);
    expect(you(impostors.single)['word'], isNull);
    expect(snapshots.where((s) => you(s)['word'] != null).length, 2);
    expect(room.seats.every((s) => s.ready == false), isTrue);
  });

  test('غير صاحب الغرفة ما ينجّمش يبدا', () {
    final room = makeRoom();
    expect(room.start('p2', words, t0), isFalse);
    expect(room.phase, RoomPhase.lobby);
  });

  test('أقل من 3 لاعبين ما تبداش', () {
    final room = makeRoom(players: 2);
    expect(room.start('p1', words, t0), isFalse);
    expect(room.phase, RoomPhase.lobby);
  });

  test('كي الكل يشوف الكلمة، النقاش يبدا', () {
    final room = makeRoom();
    room.start('p1', words, t0);
    room.markReady('p1', t0);
    room.markReady('p2', t0);
    expect(room.phase, RoomPhase.reveal);
    room.markReady('p3', t0);
    expect(room.phase, RoomPhase.discuss);
    expect(room.endsAt, t0.add(RoomEngine.discussWindow));
  });

  test('الوقت يعدّي من الكشف للنقاش للتصويت', () {
    final room = makeRoom();
    room.start('p1', words, t0);
    expect(room.tick(t0.add(room.endsAt!.difference(t0))), isTrue);
    expect(room.phase, RoomPhase.discuss);
    final discussEnd = room.endsAt!;
    expect(room.tick(discussEnd), isTrue);
    expect(room.phase, RoomPhase.vote);
    expect(room.tick(room.endsAt!), isTrue);
    expect(room.phase, RoomPhase.tally);
    expect(room.lastOutcome, 'tie');
  });

  test('التصويت: لو الكل يصوّت للغريب يلقاوه', () {
    final room = toVote(t0);
    final impostor = room.impostorId!;
    expect(
        room.vote(
            impostor, room.seats.firstWhere((s) => s.id != impostor).id, t0),
        isTrue);
    for (final s in room.seats.where((s) => s.id != impostor)) {
      expect(room.vote(s.id, impostor, t0), isTrue);
    }
    expect(room.phase, RoomPhase.lastChance);
    expect(room.caught, isTrue);
    expect(room.snapshotFor(impostor, t0).toString().contains(room.word!),
        isFalse);
    expect(room.submitGuess(impostor, 'حاجة أخرى'), isTrue);
    expect(room.phase, RoomPhase.result);
    expect(room.winner, 'crew');
    final snapshot = room.snapshotFor('p1', t0);
    final result = snapshot['result'] as Map<String, dynamic>;
    expect(result['caught'], isTrue);
    expect(result['impostorId'], impostor);
    expect(result['word'], room.word);
  });

  test('التصويت: لو الغريب ما تصوّتش عليه، يهرب', () {
    final room = toVote(t0);
    final impostor = room.impostorId!;
    final crew = room.seats.firstWhere((s) => s.id != impostor);
    for (final s in room.seats) {
      final target = s.id == crew.id
          ? room.seats.lastWhere((p) => p.id != s.id).id
          : crew.id;
      room.vote(s.id, target, t0);
    }
    expect(room.phase, RoomPhase.result);
    expect(room.caught, isFalse);
  });

  test('ما تنجّمش تصوّت لروحك ولا تصوّت مرّتين', () {
    final room = toVote(t0);
    expect(room.vote('p1', 'p1', t0), isFalse);
    expect(room.vote('p1', 'p2', t0), isTrue);
    expect(room.vote('p1', 'p3', t0), isFalse);
  });

  test('صاحب الغرفة كي يخرج، واحد آخر ياخذ البلاصة', () {
    final room = makeRoom();
    expect(room.leave('p1'), isFalse);
    expect(room.hostId, 'p2');
    expect(room.leave('p2'), isFalse);
    expect(room.leave('p3'), isTrue);
  });

  test('8 لاعبين كحد أقصى', () {
    final room = makeRoom(players: 8);
    expect(room.join('p9', 'زايد'), isFalse);
  });

  test('الكلمة ما تتشحنش للغريب في الصورة', () {
    final room = makeRoom();
    room.start('p1', words, t0);
    final impostor = room.impostorId!;
    final snapshot = room.snapshotFor(impostor, t0);
    expect(you(snapshot)['word'], isNull);
    expect(you(snapshot)['role'], 'impostor');
    expect(snapshot.toString().contains(room.word!), isFalse);
  });

  test('صاحب الغرفة يخلّص النقاش، والباقي ما ينجّمش', () {
    final room = makeRoom();
    room.start('p1', words, t0);
    for (final s in room.seats) {
      room.markReady(s.id, t0);
    }
    expect(room.phase, RoomPhase.discuss);
    expect(room.skipDiscussion('p2', t0), isFalse);
    expect(room.skipDiscussion('p1', t0), isTrue);
    expect(room.phase, RoomPhase.vote);
    expect(room.endsAt, t0.add(RoomEngine.voteWindow));
  });

  test('كي اللاعب يقطع، بلاصتو تبقى واللعبة ما تتفرّغش', () {
    final room = makeRoom();
    room.start('p1', words, t0);
    final impostor = room.impostorId!;
    expect(room.markOffline('p2', t0), isTrue);
    expect(room.seat('p2'), isNotNull);
    expect(room.seat('p2')!.online, isFalse);
    expect(room.phase, RoomPhase.reveal);
    final token = room.seat('p2')!.token;
    expect(room.rejoin(token, 'لاعب 2'), 'p2');
    expect(room.seat('p2')!.online, isTrue);
    expect(room.impostorId, impostor);
  });

  test('بلا توكن، الاسم وحدو ما يرجّعش البلاصة (حماية من الانتحال)', () {
    final room = makeRoom();
    room.markOffline('p3', t0);
    expect(room.rejoin('', 'لاعب 3'), isNull);
    expect(room.rejoin('توكن-غالط', 'لاعب 3'), isNull);
    expect(room.seat('p3')!.online, isFalse);
    expect(room.rejoin(room.seat('p3')!.token, 'لاعب 3'), 'p3');
  });

  test('الهوست كي يقطع، الهوست يتبدّل وما يرجعش وحدو', () {
    final room = makeRoom();
    room.markOffline('p1', t0);
    expect(room.hostId, 'p2');
    room.rejoin(room.seat('p1')!.token, 'الأول');
    expect(room.hostId, 'p2');
  });

  test('البلاصة تتفرّغ بعد 10 دقايق', () {
    final room = makeRoom();
    room.markOffline('p2', t0);
    expect(room.tick(t0.add(const Duration(minutes: 5))), isFalse);
    expect(room.tick(t0.add(const Duration(minutes: 11))), isTrue);
    expect(room.seat('p2'), isNull);
  });

  test('الغرفة تتفرّغ كي الكل يخرج ويعدّيو 10 دقايق', () {
    final room = makeRoom();
    for (final s in room.seats.toList()) {
      room.markOffline(s.id, t0);
    }
    expect(room.tick(t0.add(const Duration(minutes: 11))), isTrue);
    expect(room.isEmpty, isTrue);
  });

  test('الصورة فيها التوكن وحالة الاتصال', () {
    final room = makeRoom();
    final snapshot = room.snapshotFor('p2', t0);
    expect(you(snapshot)['token'], room.seat('p2')!.token);
    expect(you(snapshot)['online'], isTrue);
    final players =
        (snapshot['players'] as List<dynamic>).cast<Map<String, dynamic>>();
    expect(players.first['online'], isTrue);
  });
}
