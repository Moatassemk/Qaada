import 'dart:math';

/// مراحل غرفة «برّا السالفة» أونلاين.
enum RoomPhase { lobby, reveal, discuss, vote, result }

class RoomSeat {
  RoomSeat({required this.id, required this.name});

  final String id;
  final String name;
  bool ready = false;
  String? vote;
}

/// منطق الغرفة، بلا شبكة وبلا Flutter.
/// السيرفر ينادي عليه، والاختبارات تنادي عليه مباشرة.
class RoomEngine {
  RoomEngine({
    required this.code,
    required this.hostId,
    required this.random,
    required String hostName,
  }) {
    seats.add(RoomSeat(id: hostId, name: hostName));
  }

  static const int minPlayers = 3;
  static const int maxPlayers = 8;
  static const Duration revealWindow = Duration(seconds: 60);
  static const Duration discussWindow = Duration(minutes: 5);
  static const Duration voteWindow = Duration(seconds: 90);

  final String code;
  final Random random;
  final List<RoomSeat> seats = [];

  String hostId;
  RoomPhase phase = RoomPhase.lobby;
  String? word;
  String? impostorId;
  DateTime? endsAt;
  bool caught = false;

  RoomSeat? seat(String id) {
    for (final s in seats) {
      if (s.id == id) return s;
    }
    return null;
  }

  bool get canStart => seats.length >= minPlayers;

  bool join(String id, String name) {
    if (phase != RoomPhase.lobby) return false;
    if (seats.length >= maxPlayers) return false;
    seats.add(RoomSeat(id: id, name: name));
    return true;
  }

  /// يرجّع true كان الغرفة ولّت فارغة.
  bool leave(String id) {
    seats.removeWhere((s) => s.id == id);
    if (seats.isEmpty) return true;
    if (hostId == id) hostId = seats.first.id;
    return false;
  }

  bool start(String byId, List<String> words, DateTime now) {
    if (byId != hostId) return false;
    if (!canStart) return false;
    if (phase != RoomPhase.lobby && phase != RoomPhase.result) return false;
    if (words.isEmpty) return false;
    word = words[random.nextInt(words.length)];
    impostorId = seats[random.nextInt(seats.length)].id;
    caught = false;
    for (final s in seats) {
      s.ready = false;
      s.vote = null;
    }
    phase = RoomPhase.reveal;
    endsAt = now.add(revealWindow);
    return true;
  }

  bool markReady(String id, DateTime now) {
    if (phase != RoomPhase.reveal) return false;
    final s = seat(id);
    if (s == null) return false;
    s.ready = true;
    if (seats.every((p) => p.ready)) {
      _beginDiscuss(now);
    }
    return true;
  }

  /// صاحب الغرفة ينجّم يخلّص النقاش ويفتح التصويت.
  bool skipDiscussion(String byId, DateTime now) {
    if (byId != hostId || phase != RoomPhase.discuss) return false;
    phase = RoomPhase.vote;
    for (final s in seats) {
      s.vote = null;
    }
    endsAt = now.add(voteWindow);
    return true;
  }

  bool vote(String fromId, String targetId, DateTime now) {
    if (phase != RoomPhase.vote) return false;
    if (fromId == targetId) return false;
    final from = seat(fromId);
    if (from == null || from.vote != null) return false;
    if (seat(targetId) == null) return false;
    from.vote = targetId;
    if (seats.every((s) => s.vote != null)) {
      _finish();
    }
    return true;
  }

  /// يكمّل الوقت. يرجّع true كان فما تبديل.
  bool tick(DateTime now) {
    final end = endsAt;
    if (end == null || now.isBefore(end)) return false;
    switch (phase) {
      case RoomPhase.reveal:
        _beginDiscuss(now);
        return true;
      case RoomPhase.discuss:
        phase = RoomPhase.vote;
        for (final s in seats) {
          s.vote = null;
        }
        endsAt = now.add(voteWindow);
        return true;
      case RoomPhase.vote:
        _finish();
        return true;
      case RoomPhase.lobby:
      case RoomPhase.result:
        endsAt = null;
        return true;
    }
  }

  void _beginDiscuss(DateTime now) {
    phase = RoomPhase.discuss;
    endsAt = now.add(discussWindow);
  }

  void _finish() {
    final tally = <String, int>{};
    for (final s in seats) {
      final target = s.vote;
      if (target == null) continue;
      tally[target] = (tally[target] ?? 0) + 1;
    }
    final impostorVotes = tally[impostorId] ?? 0;
    var best = 0;
    var tied = false;
    tally.forEach((id, count) {
      if (count > best) {
        best = count;
        tied = false;
      } else if (count == best) {
        tied = true;
      }
    });
    caught = impostorVotes > 0 && impostorVotes == best && !tied;
    phase = RoomPhase.result;
    endsAt = null;
  }

  Map<String, int> get tally {
    final counts = <String, int>{};
    for (final s in seats) {
      final target = s.vote;
      if (target != null) counts[target] = (counts[target] ?? 0) + 1;
    }
    return counts;
  }

  /// صورة الغرفة من زاوية لاعب واحد. الكلمة ما تتشحنش للـ impostor.
  Map<String, dynamic> snapshotFor(String id, DateTime now) {
    final you = seat(id);
    final counts = tally;
    final me = you == null
        ? null
        : {
            'id': you.id,
            'name': you.name,
            'role': impostorId == null
                ? 'none'
                : (you.id == impostorId ? 'impostor' : 'crew'),
            'word': (impostorId != null && you.id != impostorId) ? word : null,
            'ready': you.ready,
            'voted': you.vote != null,
          };
    final players = [
      for (final s in seats)
        {
          'id': s.id,
          'name': s.name,
          'ready': s.ready,
          'voted': s.vote != null,
          'votes': counts[s.id] ?? 0,
        },
    ];
    final sorted = players.toList()
      ..sort((a, b) => (b['votes'] as int).compareTo(a['votes'] as int));
    return {
      't': 'state',
      'code': code,
      'phase': phase.name,
      'host': hostId,
      'you': me,
      'players': players,
      'endsAt': endsAt?.millisecondsSinceEpoch,
      'now': now.millisecondsSinceEpoch,
      if (phase == RoomPhase.result)
        'result': {
          'word': word,
          'impostorId': impostorId,
          'impostorName': impostorId == null ? null : seat(impostorId!)?.name,
          'caught': caught,
          'tally': [
            for (final p in sorted)
              if ((p['votes'] as int) > 0)
                {'id': p['id'], 'name': p['name'], 'votes': p['votes']},
          ],
        },
    };
  }
}
