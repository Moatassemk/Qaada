import 'dart:math';

import 'loup_engine.dart';
import 'room_engine.dart' show newSeatToken, seatTokenEquals;

export 'loup_engine.dart';

/// مراحل غرفة «ذيب في الحومة» أونلاين.
enum LoupPhase {
  lobby,
  reveal,
  night,
  morning,
  discuss,
  vote,
  tally,
  hunterShot,
  result,
}

class LoupSeat {
  LoupSeat({required this.id, required this.name, required this.token});

  final String id;
  final String name;

  /// سرّ اللاعب: يخلّيه يرجع لنفس البلاصة.
  final String token;
  bool ready = false;

  /// وقت ما خسر الاتصال. null معناها متصل.
  DateTime? offlineSince;

  bool get online => offlineSince == null;
}

/// منطق غرفة الذيب أونلاين: كل لاعب على تليفونه، والقواعد الكل من [LoupGame].
/// بلا شبكة وبلا Flutter: السيرفر ينادي عليه، والاختبارات تنادي عليه مباشرة.
class LoupRoom {
  LoupRoom({
    required this.code,
    required this.hostId,
    required this.random,
    required String hostName,
    LoupSettings? settings,
  }) : settings = settings ?? defaultSettings {
    seats.add(
      LoupSeat(id: hostId, name: hostName, token: newSeatToken(random)),
    );
  }

  /// إعدادات الغرفة الافتراضية: الكشف عند الموت، بلا صوت، ونقاش دقيقتين ونص.
  static const LoupSettings defaultSettings = LoupSettings(
    revealOnDeath: true,
    sound: false,
    discussionSeconds: 150,
  );

  static const int minDiscussionSeconds = 30;
  static const int maxDiscussionSeconds = 600;

  static const int minPlayers = 6;
  static const int maxPlayers = 24;
  static const Duration seatGrace = Duration(minutes: 10);
  static const Duration revealWindow = Duration(seconds: 60);
  static const Duration stepWindow = Duration(seconds: 30);
  static const Duration wolfStepWindow = Duration(seconds: 40);
  static const Duration morningWindow = Duration(seconds: 10);
  static const Duration voteWindow = Duration(seconds: 75);
  static const Duration revoteWindow = Duration(seconds: 45);
  static const Duration tallyWindow = Duration(seconds: 8);
  static const Duration hunterWindow = Duration(seconds: 25);

  /// مدة النقاش القديمة، محفوظة للتوافق. المدة الحقيقية في [settings].
  static const int discussionSeconds = 150;

  /// غرفة الكل فيها خارج الاتصال من مدة: تتحيّد باش ما تبقاش في الحفظ.
  static const Duration abandonedAfter = Duration(hours: 1);

  /// غرفة خاملة في اللوبي/النتيجة من مدة: تتسكّر وتحرّر الكود.
  static const Duration idleAfter = Duration(hours: 2);

  final String code;
  final Random random;
  final List<LoupSeat> seats = [];

  String hostId;
  LoupPhase phase = LoupPhase.lobby;
  LoupGame? game;
  LoupSettings settings;
  DateTime? endsAt;

  List<NightStep> steps = [];
  int stepIndex = 0;
  final Map<int, Map<String, dynamic>> _stepActions = {};

  final Map<int, LoupRole> seerSeen = {};
  final Map<int, int> votes = {};
  bool revote = false;
  List<int> tieIds = [];
  Map<int, int> lastTally = {};
  List<DeathRecord> nightDeaths = [];
  List<DeathRecord> dayDeaths = [];
  WinKind? winner;
  int? hunterShooterId;
  int? spyNamer;
  int? exposedIdiotId;

  /// آخر نشاط حقيقي في الغرفة (لتنظيف الغرف الخاملة).
  DateTime lastActivity = DateTime.now();

  /// تسلسل الغرفة كاملة، باش السيرفر يحفظها ويرجّعها بعد restart.
  Map<String, dynamic> toJson() => {
        'code': code,
        'host': hostId,
        'phase': phase.name,
        'settings': settings.toJson(),
        'endsAt': endsAt?.millisecondsSinceEpoch,
        'stepIndex': stepIndex,
        'steps': [
          for (final s in steps)
            {
              'kind': s.kind.name,
              'text': s.narratorText,
              'wait': s.fakeWaitSeconds,
              'fake': s.isFake,
            },
        ],
        'seats': [
          for (final s in seats)
            {
              'id': s.id,
              'name': s.name,
              'token': s.token,
              'ready': s.ready,
              'offlineSince': s.offlineSince?.millisecondsSinceEpoch,
            },
        ],
        'game': game?.toJson(),
        'seerSeen': {
          for (final e in seerSeen.entries) '${e.key}': e.value.name
        },
        'votes': {for (final e in votes.entries) '${e.key}': e.value},
        'revote': revote,
        'tieIds': List<int>.from(tieIds),
        'lastTally': {for (final e in lastTally.entries) '${e.key}': e.value},
        'nightDeaths': [
          for (final d in nightDeaths)
            {'playerId': d.playerId, 'cause': d.cause},
        ],
        'dayDeaths': [
          for (final d in dayDeaths) {'playerId': d.playerId, 'cause': d.cause},
        ],
        'winner': winner?.name,
        'hunterShooterId': hunterShooterId,
        'spyNamer': spyNamer,
        'exposedIdiotId': exposedIdiotId,
        'lastActivity': lastActivity.millisecondsSinceEpoch,
        // أفعال الخطوة الحالية: restart وسط الليل ما يضيّعش اختيارات
        // الذياب/الحكيمة اللي تسجّلت قبل ما تكمّل الخطوة.
        'stepActions': {
          for (final e in _stepActions.entries) '${e.key}': e.value
        },
      };

  /// يرجّع غرفة من تسلسل [toJson]. يخمّم على الغرفة الغالطة.
  factory LoupRoom.fromJson(Map<String, dynamic> json, {Random? random}) {
    int? intOf(Object? raw) => raw is num ? raw.toInt() : null;
    final rng = random ?? Random();
    final code = '${json['code'] ?? ''}';
    if (!RegExp(r'^\d{4}(\d{2})?$').hasMatch(code)) {
      throw const FormatException('كود الغرفة ناقص');
    }
    final rawSeats = json['seats'];
    if (rawSeats is! List || rawSeats.isEmpty || rawSeats.length > maxPlayers) {
      throw const FormatException('بلاصات غالطة');
    }
    final room = LoupRoom(
      code: code,
      hostId: '${json['host'] ?? ''}',
      hostName: '—',
      random: rng,
      settings: _settingsFromJson(json['settings']),
    );
    room.seats.clear();
    for (final raw in rawSeats) {
      if (raw is! Map) throw const FormatException('بلاصة غالطة');
      final id = '${raw['id'] ?? ''}';
      final token = '${raw['token'] ?? ''}';
      if (id.isEmpty || token.isEmpty || token.length > 64) {
        throw const FormatException('بلاصة بلا هوية');
      }
      if ('${raw['name'] ?? ''}'.runes.length > 32) {
        throw const FormatException('اسم طويل برشا');
      }
      if (room.seats.any((s) => s.id == id || s.token == token)) {
        throw const FormatException('بلاصة مكرّرة');
      }
      final seat = LoupSeat(
        id: id,
        name: '${raw['name'] ?? ''}',
        token: '${raw['token'] ?? ''}',
      )..ready = raw['ready'] == true;
      final offline = intOf(raw['offlineSince']);
      if (offline != null) {
        seat.offlineSince = DateTime.fromMillisecondsSinceEpoch(offline);
      }
      room.seats.add(seat);
    }
    if (room.seats.isEmpty) throw const FormatException('بلا لاعبين');
    if (room.seat(room.hostId) == null) room.hostId = room.seats.first.id;
    final savedActivity = intOf(json['lastActivity']);
    if (savedActivity != null) {
      room.lastActivity = DateTime.fromMillisecondsSinceEpoch(savedActivity);
    }
    room
      ..phase = LoupPhase.values.firstWhere(
        (p) => p.name == '${json['phase']}',
        orElse: () => LoupPhase.lobby,
      )
      ..stepIndex = intOf(json['stepIndex']) ?? 0
      ..revote = json['revote'] == true
      ..hunterShooterId = intOf(json['hunterShooterId'])
      ..spyNamer = intOf(json['spyNamer'])
      ..exposedIdiotId = intOf(json['exposedIdiotId']);
    final end = intOf(json['endsAt']);
    if (end != null) room.endsAt = DateTime.fromMillisecondsSinceEpoch(end);
    final rawGame = json['game'];
    if (rawGame is Map) {
      room.game = LoupGame.fromJson(
        Map<String, dynamic>.from(rawGame),
        random: rng,
      );
      // مؤشرات اللعبة مربوطة بترتيب البلاصات: أي اختلاف يكسّر الغرفة.
      if (room.game!.players.length != room.seats.length) {
        throw const FormatException('اللعبة ما تطابقش البلاصات');
      }
    }
    if (room.phase != LoupPhase.lobby && room.game == null) {
      throw const FormatException('مرحلة بلا لعبة');
    }
    final winnerName = json['winner'];
    if (winnerName is String) {
      for (final w in WinKind.values) {
        if (w.name == winnerName) room.winner = w;
      }
    }
    room.steps = [
      for (final raw in (json['steps'] as List? ?? const []))
        if (raw is Map)
          NightStep(
            kind: NightStepKind.values.firstWhere(
              (k) => k.name == '${raw['kind']}',
              orElse: () => NightStepKind.wolves,
            ),
            isFake: raw['fake'] == true,
            narratorText: '${raw['text'] ?? ''}',
            fakeWaitSeconds: intOf(raw['wait']) ?? 0,
          ),
    ];
    if (room.phase == LoupPhase.night &&
        room.steps.isEmpty &&
        room.game != null) {
      room.steps = room.game!.nightSteps();
      room.stepIndex = 0;
    }
    for (final entry in (json['seerSeen'] as Map? ?? const {}).entries) {
      final key = int.tryParse('${entry.key}');
      if (key == null) continue;
      for (final role in LoupRole.values) {
        if (role.name == '${entry.value}') room.seerSeen[key] = role;
      }
    }
    for (final entry in (json['votes'] as Map? ?? const {}).entries) {
      final key = int.tryParse('${entry.key}');
      final value = intOf(entry.value);
      if (key != null && value != null) room.votes[key] = value;
    }
    for (final entry in (json['lastTally'] as Map? ?? const {}).entries) {
      final key = int.tryParse('${entry.key}');
      final value = intOf(entry.value);
      if (key != null && value != null) room.lastTally[key] = value;
    }
    for (final raw in (json['tieIds'] as List? ?? const [])) {
      final id = intOf(raw);
      if (id != null) room.tieIds.add(id);
    }
    for (final raw in (json['nightDeaths'] as List? ?? const [])) {
      if (raw is Map) {
        room.nightDeaths.add(
          DeathRecord(intOf(raw['playerId']) ?? 0, '${raw['cause'] ?? ''}'),
        );
      }
    }
    for (final raw in (json['dayDeaths'] as List? ?? const [])) {
      if (raw is Map) {
        room.dayDeaths.add(
          DeathRecord(intOf(raw['playerId']) ?? 0, '${raw['cause'] ?? ''}'),
        );
      }
    }
    bool inRange(int? i) => i != null && i >= 0 && i < room.seats.length;
    room.seerSeen.removeWhere((k, _) => !inRange(k));
    room.votes.removeWhere((k, v) => !inRange(k) || !inRange(v));
    room.lastTally.removeWhere((k, _) => !inRange(k));
    room.tieIds.removeWhere((i) => !inRange(i));
    room.nightDeaths.removeWhere((d) => !inRange(d.playerId));
    room.dayDeaths.removeWhere((d) => !inRange(d.playerId));
    if (!inRange(room.hunterShooterId)) room.hunterShooterId = null;
    if (!inRange(room.spyNamer)) room.spyNamer = null;
    if (!inRange(room.exposedIdiotId)) room.exposedIdiotId = null;
    if (room.stepIndex < 0) room.stepIndex = 0;
    if (room.steps.isNotEmpty && room.stepIndex > room.steps.length) {
      room.stepIndex = room.steps.length;
    }
    final rawActions = json['stepActions'];
    if (rawActions is Map) {
      for (final entry in rawActions.entries) {
        final key = int.tryParse('${entry.key}');
        if (key == null || !inRange(key) || entry.value is! Map) continue;
        room._stepActions[key] = Map<String, dynamic>.from(entry.value as Map);
      }
    }
    return room;
  }

  /// يقرا إعدادات الغرفة من JSON بتسامح، ويصلّح مدة النقاش للحدود.
  static LoupSettings _settingsFromJson(Object? raw) {
    if (raw is! Map) return defaultSettings;
    final parsed = LoupSettings.fromJson(Map<String, dynamic>.from(raw));
    return parsed.copyWith(
      humanNarrator: false,
      sound: false,
      discussionSeconds: parsed.discussionSeconds
          .clamp(minDiscussionSeconds, maxDiscussionSeconds)
          .toInt(),
    );
  }

  /// إعدادات الغرفة من طرف صاحبها برك، وفي اللوبي برك.
  bool setSettings(String byId, LoupSettings next, DateTime now) {
    if (byId != hostId || phase != LoupPhase.lobby) return false;
    settings = next.copyWith(
      humanNarrator: false,
      sound: false,
      discussionSeconds: next.discussionSeconds
          .clamp(minDiscussionSeconds, maxDiscussionSeconds)
          .toInt(),
    );
    lastActivity = now;
    return true;
  }

  /// بعد إقلاع السيرفر: كل البلاصات تولّي خارج الاتصال (الصورة تتحفظ
  /// قبل تسكير السوكيتات)، والقيادة تتبدّل كان صاحبها ما رجعش، والمؤقّت
  /// الفايت يعاود ياخذ مدّتو. [abandonedSince] يحافظ على تنظيف الغرفة
  /// المهجورة كيما قبل.
  void resume(DateTime now, {DateTime? abandonedSince}) {
    final offline = abandonedSince ?? now;
    for (final s in seats) {
      s.offlineSince = offline;
    }
    _keepHostOnline();
    resumeClock(now);
  }

  /// بعد إقلاع السيرفر: كان الوقت فات وهو مازال في مرحلة، نعطيوه مهلة جديدة.
  void resumeClock(DateTime now) {
    final end = endsAt;
    if (end != null && end.isAfter(now)) return;
    endsAt = switch (phase) {
      LoupPhase.reveal => now.add(revealWindow),
      LoupPhase.night => now.add(
          currentStep == null ? stepWindow : _stepDuration(currentStep!),
        ),
      LoupPhase.morning => now.add(morningWindow),
      LoupPhase.discuss =>
        now.add(Duration(seconds: settings.discussionSeconds)),
      LoupPhase.vote => now.add(revote ? revoteWindow : voteWindow),
      LoupPhase.tally => now.add(tallyWindow),
      LoupPhase.hunterShot => now.add(hunterWindow),
      LoupPhase.lobby || LoupPhase.result => null,
    };
  }

  LoupSeat? seat(String id) {
    for (final s in seats) {
      if (s.id == id) return s;
    }
    return null;
  }

  int _indexOf(String id) {
    for (var i = 0; i < seats.length; i++) {
      if (seats[i].id == id) return i;
    }
    return -1;
  }

  bool get isEmpty => seats.isEmpty;
  bool get canStart =>
      seats.length >= minPlayers &&
      seats.where((s) => s.online).length >= minPlayers;
  bool get hasOnline => seats.any((s) => s.online);

  List<LoupSeat> get aliveSeats => [
        for (final s in seats)
          if (_alive(s)) s,
      ];

  bool _alive(LoupSeat s) {
    final g = game;
    if (g == null) return true;
    final i = _indexOf(s.id);
    return i >= 0 && g.players[i].alive;
  }

  LoupRole? roleOf(String id) {
    final g = game;
    final i = _indexOf(id);
    if (g == null || i < 0) return null;
    return g.players[i].role;
  }

  LoupComposition get composition =>
      game?.composition ?? suggestedComposition(max(seats.length, minPlayers));

  bool join(String id, String name) {
    if (phase != LoupPhase.lobby) return false;
    if (seats.length >= maxPlayers) return false;
    if (seats.any((s) => s.id == id)) return false;
    final wanted = name.trim().toLowerCase();
    if (seats.any((s) => s.name.trim().toLowerCase() == wanted)) {
      return false;
    }
    seats.add(LoupSeat(id: id, name: name, token: newSeatToken(random)));
    lastActivity = DateTime.now();
    // نفس قاعدة الغرفة الكلاسيكية: الراجع وسط اللعبة ما ياخذش القيادة
    // بلا ما يدري.
    _keepHostOnline();
    return true;
  }

  bool markOffline(String id, DateTime now) {
    final s = seat(id);
    if (s == null || !s.online) return false;
    s.offlineSince = now;
    _keepHostOnline();
    return true;
  }

  /// يرجّع للملاعب بلاصتو بالتوكن برك (الاسم ما يكفيش: الانتحال
  /// بالاسم كان يسرق الدور والأسرار). [name] للتوافق برك.
  String? rejoin(String token, String name) {
    if (token.isEmpty) return null;
    for (final s in seats) {
      if (seatTokenEquals(s.token, token)) {
        s.offlineSince = null;
        lastActivity = DateTime.now();
        _keepHostOnline();
        return s.id;
      }
    }
    return null;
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

  bool start(String byId, DateTime now) {
    if (byId != hostId) return false;
    if (phase != LoupPhase.lobby) return false;
    if (!canStart) return false;
    if (seats.where((s) => s.online).length < minPlayers) return false;
    lastActivity = now;
    final names = [for (final s in seats) s.name];
    final composition = suggestedComposition(names.length);
    final check = validateComposition(names.length, composition);
    if (check.errors.isNotEmpty) return false;
    game = LoupGame.start(
      names: names,
      composition: composition,
      settings: settings.copyWith(humanNarrator: false, sound: false),
      random: random,
    );
    for (final s in seats) {
      s.ready = false;
    }
    winner = null;
    nightDeaths = [];
    dayDeaths = [];
    votes.clear();
    lastTally = {};
    seerSeen.clear();
    tieIds = [];
    revote = false;
    hunterShooterId = null;
    spyNamer = null;
    exposedIdiotId = null;
    steps = [];
    stepIndex = 0;
    _stepActions.clear();
    phase = LoupPhase.reveal;
    endsAt = now.add(revealWindow);
    return true;
  }

  bool markReady(String id, DateTime now) {
    if (phase != LoupPhase.reveal) return false;
    final s = seat(id);
    if (s == null) return false;
    s.ready = true;
    lastActivity = now;
    final online = seats.where((p) => p.online).toList();
    if (online.isNotEmpty && online.every((p) => p.ready)) {
      _beginNight(now);
    }
    return true;
  }

  NightStep? get currentStep {
    if (phase != LoupPhase.night) return null;
    if (stepIndex < 0 || stepIndex >= steps.length) return null;
    return steps[stepIndex];
  }

  /// اللاعب المعني بالخطوة الحالية.
  List<LoupSeat> actorsForStep(NightStepKind kind) {
    final g = game;
    if (g == null) return const [];
    return [
      for (var i = 0; i < seats.length; i++)
        if (g.players[i].alive && _matchesActor(kind, g.players[i].role))
          seats[i],
    ];
  }

  bool _matchesActor(NightStepKind kind, LoupRole role) => switch (kind) {
        NightStepKind.thief => role == LoupRole.thief,
        NightStepKind.cupid => role == LoupRole.cupid,
        NightStepKind.loversMeet => false,
        NightStepKind.guard => role == LoupRole.guard,
        NightStepKind.wolves => role.isWolfTeam,
        NightStepKind.curious => role == LoupRole.curious,
        NightStepKind.loneWolf => role == LoupRole.loneWolf,
        NightStepKind.seer => role == LoupRole.seer,
        NightStepKind.witch => role == LoupRole.witch,
      };

  /// فعل من لاعب في الخطوة الحالية. يرجّع true كان تسجّل.
  bool act(String id, Map<String, dynamic> action, DateTime now) {
    final step = currentStep;
    final g = game;
    if (step == null || g == null) return false;
    if (phase != LoupPhase.night) return false;
    // خطوة صامتة (دور ميت/غايب): حتى حد ما ينجّم يتصرّف فيها،
    // وتكمّل وحدها بعد مهلة عشوائية كيف النداء الحقيقي.
    if (step.isFake) return false;
    final i = _indexOf(id);
    if (i < 0) return false;
    final player = g.players[i];
    if (!player.alive) return false;
    if ('${action['step']}' != step.kind.name) return false;
    if (!_matchesActor(step.kind, player.role)) return false;
    if (_stepActions.containsKey(i)) return false;

    final normalized = <String, dynamic>{'step': step.kind.name};
    switch (step.kind) {
      case NightStepKind.thief:
        final take = action['take'];
        normalized['take'] = take is int ? take : int.tryParse('$take');
      case NightStepKind.cupid:
        final a = _seatIndex(action['a']);
        final b = _seatIndex(action['b']);
        if (a == null || b == null || a == b) return false;
        if (!g.players[a].alive || !g.players[b].alive) return false;
        normalized
          ..['a'] = a
          ..['b'] = b;
      case NightStepKind.guard:
        final t = _seatIndex(action['target']);
        if (t == null || !g.players[t].alive) return false;
        if (t == g.guardLastTarget) return false;
        normalized['target'] = t;
      case NightStepKind.wolves:
        final noPackAttack = g.night == 1 && g.settings.firstNightNoKill;
        if (!noPackAttack) {
          final t = _seatIndex(action['target']);
          if (t == null) return false;
          if (!g.players[t].alive || g.players[t].role.isWolfTeam) {
            return false;
          }
          normalized['target'] = t;
          final second = _seatIndex(action['second']);
          if (second != null &&
              second != t &&
              g.players[second].alive &&
              !g.players[second].role.isWolfTeam &&
              g.bigWolfSecondVictimActive &&
              player.role == LoupRole.bigWolf) {
            normalized['second'] = second;
          }
        }
        final suspect = _seatIndex(action['suspect']);
        if (suspect != null &&
            suspect != i &&
            g.players[suspect].alive &&
            !g.players[suspect].role.isWolfTeam &&
            !g.curiousSuspectUsed) {
          normalized['suspect'] = suspect;
        }
      case NightStepKind.curious:
        // الفضولية تشوف الفريق ثم تأكّد أنها سكّرت عينيها.
        normalized['seen'] = true;
      case NightStepKind.loneWolf:
        final t = _seatIndex(action['target']);
        if (t == null) {
          normalized['target'] = null;
        } else {
          if (!g.players[t].alive || !g.players[t].role.isWolfTeam) {
            return false;
          }
          normalized['target'] = t;
        }
      case NightStepKind.seer:
        final t = _seatIndex(action['target']);
        if (t == null || !g.players[t].alive) return false;
        normalized['target'] = t;
        seerSeen[i] = g.applySeer(t);
      case NightStepKind.witch:
        final heal = _seatIndex(action['heal']);
        final kill = _seatIndex(action['kill']);
        if (heal != null) {
          if (!g.healPotionLeft) return false;
          if (!g.witchVictimIds.contains(heal)) return false;
          normalized['heal'] = heal;
        }
        if (kill != null) {
          if (!g.killPotionLeft) return false;
          if (!g.players[kill].alive || kill == i) return false;
          if (g.witchVictimIds.contains(kill)) return false;
          normalized['kill'] = kill;
        }
        if (heal != null && kill != null) return false;
      case NightStepKind.loversMeet:
        return false;
    }
    _stepActions[i] = normalized;
    lastActivity = now;
    _maybeFinishStep(now);
    return true;
  }

  int? _seatIndex(Object? raw) {
    if (raw == null) return null;
    final id = '$raw';
    if (id.isEmpty || id == 'null') return null;
    final i = _indexOf(id);
    return i < 0 ? null : i;
  }

  bool _hasWitchAction(int i) => _stepActions.containsKey(i);

  void _maybeFinishStep(DateTime now) {
    final step = currentStep;
    if (step == null) return;
    final actors = actorsForStep(step.kind);
    if (step.kind == NightStepKind.wolves) {
      final wolves = actors.where((s) => _indexOf(s.id) >= 0).toList();
      final submitted = wolves.every(
        (s) => _stepActions.containsKey(_indexOf(s.id)),
      );
      if (submitted) _resolveStep(now);
      return;
    }
    if (step.kind == NightStepKind.witch) {
      // الحكيمة تختار فعل ولا تمرّر؛ كان ما فماش حكيمة حية الخطوة ما تتعرّضش.
      if (actors.isEmpty || _hasWitchAction(_indexOf(actors.first.id))) {
        _resolveStep(now);
      }
      return;
    }
    if (actors.isEmpty) {
      _resolveStep(now);
      return;
    }
    final id = actors.first.id;
    final i = _indexOf(id);
    if (_stepActions.containsKey(i)) _resolveStep(now);
  }

  /// مهلة الخطوة: الصامتة/العشّاق مهلة قصيرة عشوائية (كيف ما
  /// صمّمها المحرّك) باش توقيت الليل ما يفضحش شكون حي.
  Duration _stepDuration(NightStep step) {
    if (step.isFake || step.kind == NightStepKind.loversMeet) {
      return Duration(seconds: step.fakeWaitSeconds.clamp(3, 15));
    }
    return step.kind == NightStepKind.wolves ? wolfStepWindow : stepWindow;
  }

  void _resolveStep(DateTime now) {
    final step = currentStep;
    final g = game;
    if (step == null || g == null) return;
    final actions = Map<int, Map<String, dynamic>>.from(_stepActions);
    try {
      switch (step.kind) {
        case NightStepKind.thief:
          final action = actions.values.firstOrNull;
          var take = action?['take'] as int?;
          if (take != null && (take < 0 || take >= g.extraCards.length)) {
            take = null;
          }
          if (take == null &&
              g.extraCards.length >= 2 &&
              g.extraCards.every((r) => r.isWolfTeam)) {
            take = 0;
          }
          g.applyThief(take);
          // الحرامي ينجم ياخذ دور حاضر في نفس الليلة. نعاود نبنيو
          // بقية النداءات بالدور الجديد، مع الحفاظ على موضع خطوة الحرامي.
          steps = g.nightSteps();
        case NightStepKind.cupid:
          final action = actions.values.firstOrNull;
          final a = action?['a'] as int?;
          final b = action?['b'] as int?;
          if (a != null && b != null && a != b) {
            g.applyCupid(a, b);
          } else {
            final alive = [
              for (var i = 0; i < g.players.length; i++)
                if (g.players[i].alive) i,
            ]..shuffle(random);
            if (alive.length >= 2) g.applyCupid(alive[0], alive[1]);
          }
        case NightStepKind.loversMeet:
          break;
        case NightStepKind.guard:
          final t = actions.values.firstOrNull?['target'] as int?;
          if (t != null) {
            try {
              g.applyGuard(t);
            } on StateError {
              // نفس هدف أمس: ما نحميوش.
            }
          }
        case NightStepKind.wolves:
          final counts = <int, int>{};
          for (final action in actions.values) {
            final t = action['target'];
            if (t is int) counts[t] = (counts[t] ?? 0) + 1;
          }
          int? victim;
          if (counts.isNotEmpty) {
            final maxVotes = counts.values.reduce(max);
            final top = [
              for (final e in counts.entries)
                if (e.value == maxVotes) e.key,
            ];
            victim = maxVotes > 0 ? top[random.nextInt(top.length)] : null;
          }
          int? second;
          for (final action in actions.values) {
            final s = action['second'];
            if (s is int) second = s;
          }
          int? suspect;
          for (final action in actions.values) {
            final s = action['suspect'];
            if (s is int) {
              suspect = s;
              break;
            }
          }
          if (suspect != null) {
            spyNamer = actions.keys.firstWhere(
              (i) => actions[i]?['suspect'] == suspect,
              orElse: () => -1,
            );
          }
          g.applyWolves(
            victimId: victim,
            secondVictimId: second,
            curiousSuspectId: suspect,
          );
        case NightStepKind.curious:
          break;
        case NightStepKind.loneWolf:
          final t = actions.values.firstOrNull?['target'] as int?;
          g.applyLoneWolf(t);
        case NightStepKind.seer:
          // النتيجة تسجّلت وقت الفعل.
          break;
        case NightStepKind.witch:
          final action = actions.values.firstOrNull;
          final heal = action?['heal'] as int?;
          final kill = action?['kill'] as int?;
          if (heal != null || kill != null) {
            g.applyWitch(healId: heal, killId: kill);
          }
      }
    } on Object {
      // فعل ما مشى (حماية مكرّرة، دواء مستعمل…): نكمّلو بلا فعل.
    }
    stepIndex++;
    _stepActions.clear();
    if (stepIndex >= steps.length) {
      _endNight(now);
    } else {
      endsAt = now.add(_stepDuration(steps[stepIndex]));
    }
  }

  void _beginNight(DateTime now) {
    final g = game;
    if (g == null) return;
    // الخطوات الصامتة تبقى: حذفها كان يفضح الأدوار الحية من
    // تسلسل النداءات وحدو، حتى بلا ما نبعثو شكون يتصرّف.
    steps = g.nightSteps();
    stepIndex = 0;
    _stepActions.clear();
    votes.clear();
    tieIds = [];
    revote = false;
    nightDeaths = [];
    dayDeaths = [];
    hunterShooterId = null;
    spyNamer = null;
    exposedIdiotId = null;
    phase = LoupPhase.night;
    if (steps.isEmpty) {
      _endNight(now);
      return;
    }
    endsAt = now.add(_stepDuration(steps.first));
  }

  void _endNight(DateTime now) {
    final g = game;
    if (g == null) return;
    nightDeaths = g.resolveNight();
    _afterDeaths(now);
  }

  void _afterDeaths(DateTime now) {
    final g = game;
    if (g == null) return;
    if (g.pendingHunters.isNotEmpty) {
      hunterShooterId = g.pendingHunters.first;
      phase = LoupPhase.hunterShot;
      endsAt = now.add(hunterWindow);
      return;
    }
    hunterShooterId = null;
    final w = g.checkWin();
    if (w != null) {
      winner = w;
      phase = LoupPhase.result;
      endsAt = null;
      return;
    }
    if (phase == LoupPhase.night) {
      phase = LoupPhase.morning;
      endsAt = now.add(morningWindow);
    } else {
      phase = LoupPhase.tally;
      endsAt = now.add(tallyWindow);
    }
  }

  /// الصيّاد يضرب آخر طلقة. targetId = null معناها يمرّر.
  bool hunterShoot(String byId, String? targetId, DateTime now) {
    if (phase != LoupPhase.hunterShot) return false;
    final g = game;
    if (g == null || hunterShooterId == null) return false;
    if (hunterShooterId! < 0 || hunterShooterId! >= seats.length) {
      return false;
    }
    lastActivity = now;
    final shooter = seats[hunterShooterId!];
    if (shooter.id != byId) return false;
    if (targetId != null) {
      final t = _seatIndex(targetId);
      if (t == null || !g.players[t].alive) return false;
      g.hunterShoot(t);
    } else {
      g.hunterPass();
    }
    hunterShooterId = null;
    if (g.pendingHunters.isNotEmpty) {
      hunterShooterId = g.pendingHunters.first;
      endsAt = now.add(hunterWindow);
      return true;
    }
    final w = g.checkWin();
    if (w != null) {
      winner = w;
      phase = LoupPhase.result;
      endsAt = null;
    } else {
      phase = LoupPhase.morning;
      endsAt = now.add(morningWindow);
    }
    return true;
  }

  bool skipDiscussion(String byId, DateTime now) {
    if (byId != hostId || phase != LoupPhase.discuss) return false;
    lastActivity = now;
    _beginVote(now);
    return true;
  }

  void _beginVote(DateTime now) {
    votes.clear();
    tieIds = [];
    lastTally = {};
    exposedIdiotId = null;
    phase = LoupPhase.vote;
    endsAt = now.add(revote ? revoteWindow : voteWindow);
  }

  bool vote(String fromId, String targetId, DateTime now) {
    if (phase != LoupPhase.vote) return false;
    final g = game;
    if (g == null) return false;
    final from = _seatIndex(fromId);
    final target = _seatIndex(targetId);
    if (from == null || target == null || from == target) return false;
    if (!g.players[from].alive || !g.players[target].alive) return false;
    // الغشيم المنكشف ما عادش عندو صوت.
    if (!g.canVote(from)) return false;
    if (votes.containsKey(from)) return false;
    // إعادة التصويت على المتعادلين برك، السيرفر يفرضها موش العميل.
    if (revote && tieIds.isNotEmpty && !tieIds.contains(target)) {
      return false;
    }
    votes[from] = target;
    lastActivity = now;
    final eligible = [
      for (var i = 0; i < g.players.length; i++)
        if (g.players[i].alive && g.canVote(i)) i,
    ];
    if (eligible.every(votes.containsKey)) _tallyVote(now);
    return true;
  }

  void _tallyVote(DateTime now) {
    final g = game;
    if (g == null) return;
    final counts = <int, int>{};
    for (final entry in votes.entries) {
      final weight = g.voteWeight(entry.key);
      if (weight <= 0) continue;
      counts[entry.value] = (counts[entry.value] ?? 0) + weight;
    }
    lastTally = counts;
    final outcome = g.tallyVote(counts, isRevote: revote);
    if (outcome.exposedIdiotId != null) {
      exposedIdiotId = outcome.exposedIdiotId;
      tieIds = [];
      final w = g.checkWin();
      if (w != null) {
        winner = w;
        phase = LoupPhase.result;
        endsAt = null;
        return;
      }
      phase = LoupPhase.tally;
      endsAt = now.add(tallyWindow);
      return;
    }
    if (outcome.eliminatedId != null) {
      g.beginDeathPhase();
      g.killPlayer(outcome.eliminatedId!, 'أخرجوه بالتصويت');
      dayDeaths = g.phaseDeaths;
      phase = LoupPhase.tally;
      _afterDeaths(now);
      return;
    }
    if (outcome.tieIds.isNotEmpty && !revote) {
      tieIds = outcome.tieIds;
      revote = true;
      _beginVote(now);
      return;
    }
    tieIds = outcome.tieIds;
    final w = g.checkWin();
    if (w != null) {
      winner = w;
      phase = LoupPhase.result;
      endsAt = null;
      return;
    }
    phase = LoupPhase.tally;
    endsAt = now.add(tallyWindow);
  }

  /// يكمّل الوقت وينقّي البلاصات القديمة. يرجّع true كان فما تبديل.
  bool tick(DateTime now) {
    var changed = false;
    if (seats.isNotEmpty &&
        seats.every((s) => s.offlineSince != null) &&
        seats.every((s) => now.difference(s.offlineSince!) > abandonedAfter)) {
      seats.clear();
      return true;
    }
    if ((phase == LoupPhase.lobby || phase == LoupPhase.result) &&
        seats.isNotEmpty &&
        now.difference(lastActivity) > idleAfter) {
      seats.clear();
      return true;
    }
    // حذف بلاصة في النتيجة يبدّل ترتيب المؤشرات مقابل اللعبة:
    // التنظيف في اللوبي برك، والغرفة الكاملة تتحيّد بالخمول.
    if (phase == LoupPhase.lobby) {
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
    }
    final end = endsAt;
    if (end == null || now.isBefore(end)) return changed;
    switch (phase) {
      case LoupPhase.reveal:
        _beginNight(now);
        return true;
      case LoupPhase.night:
        _resolveStep(now);
        return true;
      case LoupPhase.morning:
        final w = game?.checkWin();
        if (w != null) {
          winner = w;
          phase = LoupPhase.result;
          endsAt = null;
        } else {
          phase = LoupPhase.discuss;
          endsAt = now.add(Duration(seconds: settings.discussionSeconds));
        }
        return true;
      case LoupPhase.discuss:
        _beginVote(now);
        return true;
      case LoupPhase.vote:
        _tallyVote(now);
        return true;
      case LoupPhase.tally:
        _beginNight(now);
        return true;
      case LoupPhase.hunterShot:
        final shooter = hunterShooterId;
        if (shooter != null && shooter >= 0 && shooter < seats.length) {
          hunterShoot(seats[shooter].id, null, now);
        } else {
          phase = LoupPhase.morning;
          endsAt = now.add(morningWindow);
        }
        return true;
      case LoupPhase.lobby:
      case LoupPhase.result:
        endsAt = null;
        return true;
    }
  }

  bool again(String byId) {
    if (byId != hostId || phase != LoupPhase.result) return false;
    game = null;
    phase = LoupPhase.lobby;
    endsAt = null;
    winner = null;
    nightDeaths = [];
    dayDeaths = [];
    votes.clear();
    lastTally = {};
    seerSeen.clear();
    tieIds = [];
    revote = false;
    hunterShooterId = null;
    spyNamer = null;
    exposedIdiotId = null;
    steps = [];
    stepIndex = 0;
    _stepActions.clear();
    lastActivity = DateTime.now();
    for (final s in seats) {
      s.ready = false;
    }
    return true;
  }

  String _roleName(LoupRole role) => role.name;

  bool _revealRole(LoupPlayer p) {
    if (phase == LoupPhase.result) return true;
    final g = game;
    if (g != null && p.role == LoupRole.idiot && g.idiotRevealed) return true;
    return !p.alive && (game?.settings.revealOnDeath ?? true);
  }

  /// صورة الغرفة من زاوية لاعب واحد. ما تكشفش دور لاعب حي.
  Map<String, dynamic> snapshotFor(String id, DateTime now) {
    final g = game;
    final you = seat(id);
    final youIndex = _indexOf(id);
    final step = currentStep;
    final aliveCount = g == null ? seats.length : g.alivePlayers.length;
    final players = [
      for (var i = 0; i < seats.length; i++)
        {
          'id': seats[i].id,
          'name': seats[i].name,
          'online': seats[i].online,
          'ready': seats[i].ready,
          'alive': g == null ? true : g.players[i].alive,
          'votes': lastTally[i] ?? 0,
          'voted': votes.containsKey(i),
          if (g != null) 'canVote': g.canVote(i),
          if (g != null && _revealRole(g.players[i]))
            'role': _roleName(g.players[i].role),
        },
    ];
    Map<String, dynamic>? me;
    if (you != null && g != null && youIndex >= 0) {
      final p = g.players[youIndex];
      final lover = p.loverId == null ? null : g.players[p.loverId!];
      final actor = step != null && _matchesActor(step.kind, p.role) && p.alive;
      me = {
        'id': you.id,
        'name': you.name,
        'token': you.token,
        'online': you.online,
        'ready': you.ready,
        'alive': p.alive,
        'role': _roleName(p.role),
        'team': p.role.team.name,
        'loverId': p.loverId == null ? null : seats[p.loverId!].id,
        'loverName': lover?.name,
        'wolves': [
          if ((p.role.isWolfTeam || p.role == LoupRole.loneWolf) && p.alive)
            for (var i = 0; i < seats.length; i++)
              if (i != youIndex &&
                  g.players[i].role.isWolfTeam &&
                  g.players[i].alive)
                seats[i].name,
        ],
        'wolfIds': [
          if ((p.role.isWolfTeam || p.role == LoupRole.loneWolf) && p.alive)
            for (var i = 0; i < seats.length; i++)
              if (i != youIndex &&
                  g.players[i].role.isWolfTeam &&
                  g.players[i].alive)
                seats[i].id,
        ],
        'seerSeen': [
          for (final e in seerSeen.entries)
            if (p.role == LoupRole.seer && e.key >= 0 && e.key < seats.length)
              {
                'id': seats[e.key].id,
                'name': seats[e.key].name,
                'role': _roleName(e.value),
              },
        ],
        'extraCards': [
          if (p.alive &&
              p.role == LoupRole.thief &&
              step?.kind == NightStepKind.thief)
            for (final r in g.extraCards) _roleName(r),
        ],
        'spiedWolves': [
          if (p.alive &&
              p.role == LoupRole.curious &&
              step?.kind == NightStepKind.curious)
            for (var i = 0; i < seats.length; i++)
              if (g.players[i].role.isWolfTeam && g.players[i].alive)
                {'id': seats[i].id, 'name': seats[i].name},
        ],
        'canAct': actor && !_stepActions.containsKey(youIndex),
        'acted': _stepActions.containsKey(youIndex),
        'canVote': g.canVote(youIndex),
        'voteWeight': g.voteWeight(youIndex),
        'witchVictims': [
          if (p.alive &&
              p.role == LoupRole.witch &&
              step?.kind == NightStepKind.witch)
            for (final v in g.witchVictimIds)
              if (v >= 0 && v < seats.length)
                {'id': seats[v].id, 'name': seats[v].name},
        ],
        // حالة الأدوية للحكيمة برك، موش لكل لاعب.
        if (p.alive && p.role == LoupRole.witch)
          'healLeft': g.healPotionLeft,
        if (p.alive && p.role == LoupRole.witch)
          'killLeft': g.killPotionLeft,
        // أعلام الذياب لفريق الذياب برك (كانت تفضح وجود/حياة أدوار).
        if (p.alive && p.role.isWolfTeam)
          'noPackAttackTonight': g.night == 1 && g.settings.firstNightNoKill,
        if (p.alive && p.role.isWolfTeam)
          'bigWolfActive': g.bigWolfSecondVictimActive,
        if (p.alive && p.role.isWolfTeam)
          'curiousActive': g.roleAlive(LoupRole.curious),
        if (p.alive && p.role.isWolfTeam) 'spyNamed': g.curiousSuspectUsed,
        'isHunterShooter': hunterShooterId == youIndex,
      };
    } else if (you != null) {
      me = {
        'id': you.id,
        'name': you.name,
        'token': you.token,
        'online': you.online,
        'ready': you.ready,
        'alive': true,
      };
    }
    return {
      't': 'state',
      'game': 'loup',
      'code': code,
      'phase': phase.name,
      'host': hostId,
      'round': g?.night ?? 0,
      'players': players,
      'you': me,
      'aliveCount': aliveCount,
      'endsAt': endsAt?.millisecondsSinceEpoch,
      'now': now.millisecondsSinceEpoch,
      'minPlayers': minPlayers,
      'maxPlayers': maxPlayers,
      'canStart': canStart,
      'settings': settings.toJson(),
      if (exposedIdiotId != null &&
          exposedIdiotId! >= 0 &&
          exposedIdiotId! < seats.length)
        'exposedIdiot': {
          'id': seats[exposedIdiotId!].id,
          'name': seats[exposedIdiotId!].name,
        },
      if (g == null)
        'composition': {
          'wolves': composition.wolves,
          'specials': [for (final r in composition.specials) _roleName(r)],
        },
      if (g != null) ...{
        'night': g.night,
        'deaths': [
          for (final d in [...nightDeaths, ...dayDeaths])
            if (d.playerId >= 0 && d.playerId < seats.length)
              {
                'id': seats[d.playerId].id,
                'name': seats[d.playerId].name,
                'cause': d.cause,
                if (_revealRole(g.players[d.playerId]))
                  'role': _roleName(g.players[d.playerId].role),
              },
        ],
        if (step != null)
          'step': {
            'kind': step.kind.name,
            'text': step.narratorText,
            // شكون يتصرّف ما يتبعثش: كان يفضح دور كل لاعب حي
            // (الشوّافة/الحكيمة/الذياب) لكل الغرفة كل ليلة.
            // العميل يعرف كان هو المعني من you.canAct.
            'deadline': endsAt?.millisecondsSinceEpoch,
          },
        if (phase == LoupPhase.tally)
          'lastTally': [
            for (final e in lastTally.entries)
              if (e.key >= 0 && e.key < seats.length)
                {
                  'id': seats[e.key].id,
                  'name': seats[e.key].name,
                  'votes': e.value,
                },
          ],
        if (tieIds.isNotEmpty)
          'tieIds': [
            for (final i in tieIds)
              if (i >= 0 && i < seats.length) seats[i].id,
          ],
        if (phase == LoupPhase.result)
          'result': {
            'winner': winner?.name,
            'allRoles': [
              for (var i = 0; i < seats.length; i++)
                {
                  'id': seats[i].id,
                  'name': seats[i].name,
                  'role': _roleName(g.players[i].role),
                  'alive': g.players[i].alive,
                },
            ],
          },
      },
    };
  }
}
