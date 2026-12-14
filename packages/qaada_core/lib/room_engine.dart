import 'dart:math';

import 'impostor_rules.dart';

/// مراحل غرفة «شكون ما يعرفش؟» أونلاين.
enum RoomPhase { lobby, reveal, discuss, vote, tally, lastChance, result }

class RoomSeat {
  RoomSeat({required this.id, required this.name, required this.token});

  final String id;
  final String name;

  /// سرّ اللاعب: يخلّيه يرجع لنفس البلاصة.
  final String token;
  bool ready = false;
  bool eliminated = false;
  String? vote;

  /// وقت ما خسر الاتصال. null معناها متصل.
  DateTime? offlineSince;

  bool get online => offlineSince == null;
}

const String _tokenAlphabet = 'abcdefghjkmnpqrstuvwxyz23456789';

String newSeatToken(Random random) => String.fromCharCodes(
      List.generate(
        10,
        (_) => _tokenAlphabet.codeUnitAt(random.nextInt(_tokenAlphabet.length)),
      ),
    );

/// منطق الغرفة، بلا شبكة وبلا Flutter.
/// السيرفر ينادي عليه، والاختبارات تنادي عليه مباشرة.
class RoomEngine {
  RoomEngine({
    required this.code,
    required this.hostId,
    required this.random,
    required String hostName,
  }) {
    seats.add(
      RoomSeat(id: hostId, name: hostName, token: newSeatToken(random)),
    );
  }

  /// استرجاع غرفة محفوظة: البلاصات تتزاد من `fromJson`.
  RoomEngine._restore({
    required this.code,
    required this.hostId,
    required this.random,
  });

  static const int minPlayers = 3;
  static const int maxPlayers = 8;
  static const Duration revealWindow = Duration(seconds: 60);
  static const Duration discussWindow = Duration(minutes: 5);
  static const Duration voteWindow = Duration(seconds: 90);
  static const Duration tallyWindow = Duration(seconds: 10);
  static const Duration guessWindow = Duration(seconds: 45);

  /// البلاصة تبقى محفوظة هالمدة كي اللاعب يخرج.
  static const Duration seatGrace = Duration(minutes: 10);

  final String code;
  final Random random;
  final List<RoomSeat> seats = [];

  String hostId;
  RoomPhase phase = RoomPhase.lobby;
  String? word;
  String? impostorId;
  DateTime? endsAt;
  bool caught = false;
  VoteTiming voteTiming = VoteTiming.afterEachRound;
  int round = 1;
  String? winner;
  String? guess;
  bool? guessCorrect;
  String? lastOutcome;
  String? lastEliminatedId;
  Map<String, int> lastTally = {};
  final List<Map<String, dynamic>> voteHistory = [];

  /// صورة الغرفة كاملة للحفظ: الأسرار، البلاصات، الوقت والتصويتات.
  Map<String, dynamic> toJson() => {
        'code': code,
        'host': hostId,
        'phase': phase.name,
        'word': word,
        'impostor': impostorId,
        'endsAt': endsAt?.millisecondsSinceEpoch,
        'caught': caught,
        'voteTiming': voteTiming.wireName,
        'round': round,
        'winner': winner,
        'guess': guess,
        'guessCorrect': guessCorrect,
        'lastOutcome': lastOutcome,
        'lastEliminatedId': lastEliminatedId,
        'lastTally': lastTally,
        'voteHistory': voteHistory,
        'seats': [
          for (final s in seats)
            {
              'id': s.id,
              'name': s.name,
              'token': s.token,
              'ready': s.ready,
              'eliminated': s.eliminated,
              'vote': s.vote,
              'offlineSince': s.offlineSince?.millisecondsSinceEpoch,
            },
        ],
      };

  /// يرجّع null كان الحفظ خايب.
  static RoomEngine? fromJson(
    Map<String, dynamic> json, {
    required Random random,
  }) {
    final code = '${json['code'] ?? ''}';
    final hostId = '${json['host'] ?? ''}';
    if (code.isEmpty || hostId.isEmpty) return null;
    final rawSeats = json['seats'];
    if (rawSeats is! List || rawSeats.isEmpty) return null;
    final room = RoomEngine._restore(
      code: code,
      hostId: hostId,
      random: random,
    );
    for (final raw in rawSeats) {
      if (raw is! Map) continue;
      final id = '${raw['id'] ?? ''}';
      final name = '${raw['name'] ?? ''}';
      final token = '${raw['token'] ?? ''}';
      if (id.isEmpty || token.isEmpty) continue;
      final seat = RoomSeat(id: id, name: name, token: token)
        ..ready = raw['ready'] == true
        ..eliminated = raw['eliminated'] == true
        ..vote = raw['vote'] == null ? null : '${raw['vote']}';
      final offline = raw['offlineSince'];
      if (offline is num) {
        seat.offlineSince =
            DateTime.fromMillisecondsSinceEpoch(offline.toInt());
      }
      room.seats.add(seat);
    }
    if (room.seats.isEmpty) return null;
    if (room.seat(hostId) == null) room.hostId = room.seats.first.id;
    room
      ..phase = RoomPhase.values.firstWhere(
        (p) => p.name == json['phase'],
        orElse: () => RoomPhase.lobby,
      )
      ..word = json['word'] == null ? null : '${json['word']}'
      ..impostorId =
          json['impostor'] == null ? null : '${json['impostor']}'
      ..caught = json['caught'] == true
      ..voteTiming = VoteTiming.fromWire(json['voteTiming'])
      ..round = (json['round'] as num?)?.toInt() ?? 1
      ..winner = json['winner'] == null ? null : '${json['winner']}'
      ..guess = json['guess'] == null ? null : '${json['guess']}'
      ..guessCorrect = json['guessCorrect'] as bool?
      ..lastOutcome =
          json['lastOutcome'] == null ? null : '${json['lastOutcome']}'
      ..lastEliminatedId = json['lastEliminatedId'] == null
          ? null
          : '${json['lastEliminatedId']}';
    final endsAt = json['endsAt'];
    if (endsAt is num) {
      room.endsAt = DateTime.fromMillisecondsSinceEpoch(endsAt.toInt());
    }
    final tally = json['lastTally'];
    if (tally is Map) {
      room.lastTally = {
        for (final e in tally.entries)
          if (e.value is num) '${e.key}': (e.value as num).toInt(),
      };
    }
    final history = json['voteHistory'];
    if (history is List) {
      for (final entry in history) {
        if (entry is Map) {
          room.voteHistory.add(Map<String, dynamic>.from(entry));
        }
      }
    }
    return room;
  }

  /// بعد restart: مؤقّت فات يعاود ياخذ مدّتو كاملة.
  void resume(DateTime now) {
    final end = endsAt;
    if (end == null || end.isAfter(now)) return;
    final window = _windowOf(phase);
    endsAt = window == null ? null : now.add(window);
  }

  Duration? _windowOf(RoomPhase value) => switch (value) {
        RoomPhase.reveal => revealWindow,
        RoomPhase.discuss =>
          voteTiming == VoteTiming.manual ? null : discussWindow,
        RoomPhase.vote => voteWindow,
        RoomPhase.tally => tallyWindow,
        RoomPhase.lastChance => guessWindow,
        RoomPhase.lobby || RoomPhase.result => null,
      };

  RoomSeat? seat(String id) {
    for (final s in seats) {
      if (s.id == id) return s;
    }
    return null;
  }

  bool get canStart => seats.length >= minPlayers;
  bool get isEmpty => seats.isEmpty;
  bool get hasOnline => seats.any((s) => s.online);
  List<RoomSeat> get aliveSeats => [
        for (final s in seats)
          if (!s.eliminated) s
      ];

  bool join(String id, String name) {
    if (phase != RoomPhase.lobby) return false;
    if (seats.length >= maxPlayers) return false;
    seats.add(RoomSeat(id: id, name: name, token: newSeatToken(random)));
    return true;
  }

  /// يرجّع true كان الغرفة ولّت فارغة.
  bool leave(String id) {
    seats.removeWhere((s) => s.id == id);
    if (seats.isEmpty) return true;
    _keepHostOnline();
    return false;
  }

  /// اللاعب خسر الاتصال: نخلّيو بلاصتو، وما ننهيوش اللعبة.
  bool markOffline(String id, DateTime now) {
    final s = seat(id);
    if (s == null || !s.online) return false;
    s.offlineSince = now;
    _keepHostOnline();
    return true;
  }

  /// يرجّع للملاعب بلاصتو بالتوكن. كان التوكن ضاع، نفس الاسم يخدم.
  String? rejoin(String token, String name) {
    RoomSeat? target;
    if (token.isNotEmpty) {
      for (final s in seats) {
        if (s.token == token) {
          target = s;
          break;
        }
      }
    }
    if (target == null) {
      for (final s in seats) {
        if (!s.online && s.name == name) {
          target = s;
          break;
        }
      }
    }
    if (target == null) return null;
    target.offlineSince = null;
    return target.id;
  }

  void _keepHostOnline() {
    if (seats.isEmpty) return;
    final host = seat(hostId);
    if (host != null && host.online) return;
    for (final s in seats) {
      if (s.online) {
        hostId = s.id;
        return;
      }
    }
  }

  bool setVoteTiming(String byId, VoteTiming timing) {
    if (byId != hostId) return false;
    if (phase != RoomPhase.lobby && phase != RoomPhase.result) return false;
    voteTiming = timing;
    return true;
  }

  bool start(String byId, List<String> words, DateTime now) {
    if (byId != hostId) return false;
    if (!canStart) return false;
    if (phase != RoomPhase.lobby && phase != RoomPhase.result) return false;
    if (words.isEmpty) return false;
    word = words[random.nextInt(words.length)];
    impostorId = seats[random.nextInt(seats.length)].id;
    caught = false;
    round = 1;
    winner = null;
    guess = null;
    guessCorrect = null;
    lastOutcome = null;
    lastEliminatedId = null;
    lastTally = {};
    voteHistory.clear();
    for (final s in seats) {
      s.ready = false;
      s.eliminated = false;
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

  /// صاحب الغرفة يخلّص النقاش: يفتح التصويت، ولا يكشف النتيجة
  /// كان اللعب من غير تصويت.
  bool skipDiscussion(String byId, DateTime now) {
    if (byId != hostId || phase != RoomPhase.discuss) return false;
    if (voteTiming == VoteTiming.none) {
      _finishWithoutVote();
    } else {
      _beginVote(now);
    }
    return true;
  }

  bool vote(String fromId, String targetId, DateTime now) {
    if (phase != RoomPhase.vote) return false;
    if (fromId == targetId) return false;
    final from = seat(fromId);
    final target = seat(targetId);
    if (from == null || target == null) return false;
    if (from.eliminated || target.eliminated || from.vote != null) {
      return false;
    }
    from.vote = targetId;
    if (aliveSeats.every((s) => s.vote != null)) {
      _resolveVote(now);
    }
    return true;
  }

  /// الفرصة الأخيرة: الغريب يكتب الكلمة السرّية.
  bool submitGuess(String byId, String value) {
    if (phase != RoomPhase.lastChance || byId != impostorId) return false;
    guess = value.trim();
    guessCorrect = word != null && impostorGuessMatches(guess!, word!);
    winner = guessCorrect! ? 'impostor' : 'crew';
    phase = RoomPhase.result;
    endsAt = null;
    return true;
  }

  /// يكمّل الوقت وينقّي البلاصات القديمة. يرجّع true كان فما تبديل.
  bool tick(DateTime now) {
    var changed = false;
    final expired = [
      for (final s in seats)
        if (s.offlineSince != null &&
            now.difference(s.offlineSince!) > seatGrace)
          s,
    ];
    if (expired.isNotEmpty) {
      for (final s in expired) {
        seats.remove(s);
      }
      _keepHostOnline();
      changed = true;
    }
    final end = endsAt;
    if (end == null || now.isBefore(end)) return changed;
    switch (phase) {
      case RoomPhase.reveal:
        _beginDiscuss(now);
        return true;
      case RoomPhase.discuss:
        if (voteTiming == VoteTiming.manual) {
          endsAt = null;
          return true;
        }
        if (voteTiming == VoteTiming.none) {
          _finishWithoutVote();
        } else {
          _beginVote(now);
        }
        return true;
      case RoomPhase.vote:
        _resolveVote(now);
        return true;
      case RoomPhase.tally:
        round++;
        _beginDiscuss(now);
        return true;
      case RoomPhase.lastChance:
        guess = '';
        guessCorrect = false;
        winner = 'crew';
        phase = RoomPhase.result;
        endsAt = null;
        return true;
      case RoomPhase.lobby:
      case RoomPhase.result:
        endsAt = null;
        return true;
    }
  }

  void _beginDiscuss(DateTime now) {
    phase = RoomPhase.discuss;
    endsAt = voteTiming == VoteTiming.manual ? null : now.add(discussWindow);
  }

  void _beginVote(DateTime now) {
    phase = RoomPhase.vote;
    for (final s in seats) {
      s.vote = null;
    }
    endsAt = now.add(voteWindow);
  }

  void _finishWithoutVote() {
    caught = false;
    winner = 'impostor';
    lastOutcome = 'noVote';
    phase = RoomPhase.result;
    endsAt = null;
  }

  void _resolveVote(DateTime now) {
    final resolution = resolveVotes<String>([
      for (final s in aliveSeats)
        if (s.vote != null) s.vote!,
    ]);
    lastTally = resolution.tally;
    lastEliminatedId = null;
    if (resolution.tied || resolution.top == null) {
      lastOutcome = 'tie';
      voteHistory.add({
        'round': round,
        'outcome': lastOutcome,
        'tally': Map<String, int>.from(lastTally),
      });
      phase = RoomPhase.tally;
      endsAt = now.add(tallyWindow);
      return;
    }
    final top = resolution.top!;
    if (top == impostorId) {
      caught = true;
      lastOutcome = 'caught';
      voteHistory.add({
        'round': round,
        'outcome': lastOutcome,
        'eliminatedId': top,
        'tally': Map<String, int>.from(lastTally),
      });
      phase = RoomPhase.lastChance;
      endsAt = now.add(guessWindow);
      return;
    }
    final eliminated = seat(top)!;
    eliminated.eliminated = true;
    lastEliminatedId = top;
    lastOutcome = 'wrongElimination';
    voteHistory.add({
      'round': round,
      'outcome': lastOutcome,
      'eliminatedId': top,
      'tally': Map<String, int>.from(lastTally),
    });
    if (aliveSeats.length <= 2) {
      caught = false;
      winner = 'impostor';
      phase = RoomPhase.result;
      endsAt = null;
    } else {
      phase = RoomPhase.tally;
      endsAt = now.add(tallyWindow);
    }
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
            'token': you.token,
            'online': you.online,
            'role': impostorId == null
                ? 'none'
                : (you.id == impostorId ? 'impostor' : 'crew'),
            'word': (impostorId != null && you.id != impostorId) ? word : null,
            'ready': you.ready,
            'eliminated': you.eliminated,
            'voted': you.vote != null,
          };
    final players = [
      for (final s in seats)
        {
          'id': s.id,
          'name': s.name,
          'online': s.online,
          'ready': s.ready,
          'eliminated': s.eliminated,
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
      'voteTiming': voteTiming.wireName,
      'round': round,
      'lastOutcome': lastOutcome,
      'lastEliminatedId': lastEliminatedId,
      'lastEliminatedName':
          lastEliminatedId == null ? null : seat(lastEliminatedId!)?.name,
      'lastTally': [
        for (final p in sorted)
          if ((lastTally[p['id']] ?? 0) > 0)
            {'id': p['id'], 'name': p['name'], 'votes': lastTally[p['id']]},
      ],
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
          'winner': winner,
          'guess': guess,
          'guessCorrect': guessCorrect,
          'voteHistory': voteHistory,
          'tally': [
            for (final p in sorted)
              if ((p['votes'] as int) > 0)
                {'id': p['id'], 'name': p['name'], 'votes': p['votes']},
          ],
        },
    };
  }
}
