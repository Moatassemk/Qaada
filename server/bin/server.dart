// سيرفر «شكون ما يعرفش؟» أونلاين.
//
// التشغيل:
//   dart run bin/server.dart
//   PORT=8080 HOST=0.0.0.0 dart run bin/server.dart
//
// بلا حزم زايدة: dart:io برك.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:qaada_core/qaada_core.dart';

import '../lib/state_store.dart';

/// نسخة البروتوكول: تتبدّل كل ما تزيد قدرة جديدة،
/// باش نتحقّقو من /health اللي النشر الجديد وصل بالحق.
/// 2: الغرف والتصويت الأساسي. 3: توقيت التصويت والفرصة الأخيرة.
/// 4: غرف «ذيب في الحومة» أونلاين.
/// 5: حفظ الغرفتين في snapshot واحد (version 2).
const int protocolVersion = 5;

class _Connection {
  _Connection(this.socket);

  final WebSocket socket;
  String? playerId;
  String? code;
  String? loupCode;
  DateTime lastSeen = DateTime.now();
}

class OnlineServer {
  OnlineServer._(this._http, this._random);

  final HttpServer _http;
  final Random _random;
  final Map<String, RoomEngine> _rooms = {};
  final Map<String, LoupRoom> _loupRooms = {};
  final Map<WebSocket, _Connection> _connections = {};
  Timer? _ticker;
  Timer? _snapshotTimer;

  /// مخزن حالة غرف الذيب (ملف ولا Upstash). null معناها الحفظ مسكّر.
  StateStore? _store;
  bool _stateDirty = false;
  int _nextPlayer = 1;

  static Future<OnlineServer> start({
    String host = '127.0.0.1',
    int port = 8080,
  }) async {
    final http = await HttpServer.bind(host, port);
    final server = OnlineServer._(http, Random());
    server._store = stateStoreFromEnv();
    await server._loadState();
    server._ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => server._tick(),
    );
    server._snapshotTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        if (server._stateDirty) server._saveState();
      },
    );
    server._listen();
    return server;
  }

  int get port => _http.port;
  int get roomCount => _rooms.length;

  void _listen() {
    _http.listen((request) async {
      if (request.uri.path == '/health') {
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'ok': true,
            'version': protocolVersion,
            'features': ['voteTiming', 'lastChanceGuess', 'rejoin', 'loup'],
            'rooms': _rooms.length + _loupRooms.length,
            'loupRooms': _loupRooms.length,
            'persistence': _store != null,
            'storage': _store?.kind ?? 'off',
            'players': _connections.length,
          }));
        await request.response.close();
        return;
      }
      if (WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        _onSocket(socket);
        return;
      }
      request.response
        ..statusCode = HttpStatus.notFound
        ..write('qaada online server');
      await request.response.close();
    });
  }

  void _onSocket(WebSocket socket) {
    final conn = _Connection(socket);
    _connections[socket] = conn;
    socket.listen(
      (raw) => _onMessage(conn, raw),
      onDone: () => _drop(conn),
      onError: (Object _) => _drop(conn),
      cancelOnError: true,
    );
  }

  void _onMessage(_Connection conn, dynamic raw) {
    conn.lastSeen = DateTime.now();
    if (raw is! String) return;
    Map<String, dynamic> message;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      message = decoded;
    } on FormatException {
      _error(conn, 'الرسالة ما تفهمتش');
      return;
    }
    final type = message['t'];
    switch (type) {
      case 'create':
        _create(conn, _nameOf(message));
      case 'join':
        _join(conn, _nameOf(message), '${message['code'] ?? ''}');
      case 'start':
        _start(conn);
      case 'ready':
        _ready(conn);
      case 'rejoin':
        _rejoin(conn, message);
      case 'skip':
        _skip(conn);
      case 'voteTiming':
        _voteTiming(conn, message['timing']);
      case 'vote':
        _vote(conn, '${message['target'] ?? ''}');
      case 'guess':
        _guess(conn, '${message['value'] ?? ''}');
      case 'loupCreate':
        _loupCreate(conn, _nameOf(message));
      case 'loupJoin':
        _loupJoin(conn, _nameOf(message), '${message['code'] ?? ''}');
      case 'loupRejoin':
        _loupRejoin(conn, message);
      case 'loupStart':
        _loupStart(conn);
      case 'loupReady':
        _loupReady(conn);
      case 'loupAct':
        _loupAct(conn, message['action']);
      case 'loupVote':
        _loupVote(conn, '${message['target'] ?? ''}');
      case 'loupHunter':
        _loupHunter(conn, message['target']);
      case 'loupSkip':
        _loupSkip(conn);
      case 'loupAgain':
        _loupAgain(conn);
      case 'ping':
        _send(conn, {'t': 'pong'});
      default:
        _error(conn, 'طلب ما نعرفوهش');
    }
  }

  String _nameOf(Map<String, dynamic> message) {
    final name = '${message['name'] ?? ''}'.trim();
    if (name.isEmpty) return 'لاعب';
    final runes = name.runes.toList();
    return runes.length > 16 ? String.fromCharCodes(runes.take(16)) : name;
  }

  void _create(_Connection conn, String name) {
    if (conn.playerId != null) return;
    String code;
    do {
      code = '${1000 + _random.nextInt(9000)}';
    } while (_rooms.containsKey(code));
    final id = 'p${_nextPlayer++}';
    final room = RoomEngine(
      code: code,
      hostId: id,
      hostName: name,
      random: _random,
    );
    _rooms[code] = room;
    conn
      ..playerId = id
      ..code = code;
    _send(conn, {
      't': 'welcome',
      'you': id,
      'code': code,
      'token': room.seat(id)?.token,
    });
    _broadcast(room);
  }

  void _join(_Connection conn, String name, String rawCode) {
    if (conn.playerId != null) return;
    final code = rawCode.trim();
    final room = _rooms[code];
    if (room == null) {
      _error(conn, 'الغرفة ما موجودةش. راجع الكود.');
      return;
    }
    if (room.phase != RoomPhase.lobby) {
      _error(conn, 'اللعبة بدات. تسنّى الدور الجاي.');
      return;
    }
    if (room.seats.length >= RoomEngine.maxPlayers) {
      _error(conn, 'الغرفة عامرة (8 لاعبين).');
      return;
    }
    final id = 'p${_nextPlayer++}';
    if (!room.join(id, name)) {
      _error(conn, 'ما نجّمناش نزيدوك في الغرفة.');
      return;
    }
    conn
      ..playerId = id
      ..code = code;
    _send(conn, {
      't': 'welcome',
      'you': id,
      'code': code,
      'token': room.seat(id)?.token,
    });
    _broadcast(room);
  }

  void _rejoin(_Connection conn, Map<String, dynamic> message) {
    if (conn.playerId != null) return;
    final code = '${message['code'] ?? ''}'.trim();
    final room = _rooms[code];
    if (room == null) {
      _error(conn, 'الغرفة تسكّرت. اعمل غرفة جديدة.');
      return;
    }
    final id = room.rejoin('${message['token'] ?? ''}', _nameOf(message));
    if (id == null) {
      _error(conn, 'ما لقيناش بلاصتك. يمكن فاتت أكثر من 10 دقايق.');
      return;
    }
    // كان فما اتصال قديم لنفس البلاصة، نسكّروه باش ما يعلّمش
    // اللاعب offline كي يتسكّر وحدو بعد الرجوع.
    for (final other in _connections.values.toList()) {
      if (!identical(other, conn) &&
          other.code == code &&
          other.playerId == id) {
        _connections.remove(other.socket);
        other
          ..playerId = null
          ..code = null;
        other.socket.close();
      }
    }
    conn
      ..playerId = id
      ..code = code;
    _send(conn, {
      't': 'welcome',
      'you': id,
      'code': code,
      'token': room.seat(id)?.token,
    });
    _broadcast(room);
  }

  void _start(_Connection conn) {
    final room = _roomOf(conn);
    if (room == null) return;
    final ok = room.start(conn.playerId!, impostorWords, DateTime.now());
    if (!ok) {
      _error(conn,
          'ما تنجّمش تبدا اللعبة. لازم 3 لاعبين على الأقل، وصاحب الغرفة برك يبدا.');
      return;
    }
    _broadcast(room);
  }

  void _ready(_Connection conn) {
    final room = _roomOf(conn);
    if (room == null) return;
    if (room.markReady(conn.playerId!, DateTime.now())) {
      _broadcast(room);
    }
  }

  void _skip(_Connection conn) {
    final room = _roomOf(conn);
    if (room == null) return;
    if (room.skipDiscussion(conn.playerId!, DateTime.now())) {
      _broadcast(room);
    }
  }

  void _vote(_Connection conn, String target) {
    final room = _roomOf(conn);
    if (room == null) return;
    if (room.vote(conn.playerId!, target, DateTime.now())) {
      _broadcast(room);
    }
  }

  /// صاحب الغرفة يختار توقيت التصويت: بعد كل جولة، وقت ما يحبّ،
  /// ولا من غير تصويت. المحرّك يرفض كان ما هوش صاحب الغرفة
  /// ولا اللعبة بدات.
  void _voteTiming(_Connection conn, Object? timing) {
    final room = _roomOf(conn);
    if (room == null) return;
    if (room.setVoteTiming(conn.playerId!, VoteTiming.fromWire(timing))) {
      _broadcast(room);
    } else {
      _error(conn,
          'توقيت التصويت يتبدّل قبل ما تبدا اللعبة، وصاحب الغرفة برك يبدّلو.');
    }
  }

  /// الفرصة الأخيرة: اللي ما يعرفش، بعد ما يتشدّ، يخمّن الكلمة.
  void _guess(_Connection conn, String value) {
    final room = _roomOf(conn);
    if (room == null) return;
    if (room.submitGuess(conn.playerId!, value)) {
      _broadcast(room);
    }
  }

  RoomEngine? _roomOf(_Connection conn) {
    final code = conn.code;
    if (code == null) return null;
    return _rooms[code];
  }

  // --- غرف «ذيب في الحومة» ---

  void _loupCreate(_Connection conn, String name) {
    if (conn.loupCode != null) return;
    String code;
    do {
      code = '${1000 + _random.nextInt(9000)}';
    } while (_loupRooms.containsKey(code) || _rooms.containsKey(code));
    final id = 'p${_nextPlayer++}';
    final room = LoupRoom(
      code: code,
      hostId: id,
      random: _random,
      hostName: name,
    );
    _loupRooms[code] = room;
    conn
      ..playerId = id
      ..loupCode = code;
    _send(conn, {
      't': 'welcome',
      'you': id,
      'code': code,
      'token': room.seat(id)?.token,
      'game': 'loup',
    });
    _loupBroadcast(room);
  }

  void _loupJoin(_Connection conn, String name, String rawCode) {
    if (conn.loupCode != null) return;
    final code = rawCode.trim();
    final room = _loupRooms[code];
    if (room == null) {
      _error(conn, 'الغرفة ما موجودةش. راجع الكود.');
      return;
    }
    if (room.phase != LoupPhase.lobby) {
      _error(conn, 'اللعبة بدات. تسنّى الدور الجاي.');
      return;
    }
    if (room.seats.length >= LoupRoom.maxPlayers) {
      _error(conn, 'الغرفة عامرة (18 لاعب).');
      return;
    }
    final id = 'p${_nextPlayer++}';
    if (!room.join(id, name)) {
      _error(conn, 'ما نجّمناش نزيدوك في الغرفة.');
      return;
    }
    conn
      ..playerId = id
      ..loupCode = code;
    _send(conn, {
      't': 'welcome',
      'you': id,
      'code': code,
      'token': room.seat(id)?.token,
      'game': 'loup',
    });
    _loupBroadcast(room);
  }

  void _loupRejoin(_Connection conn, Map<String, dynamic> message) {
    if (conn.loupCode != null) return;
    final code = '${message['code'] ?? ''}'.trim();
    final room = _loupRooms[code];
    if (room == null) {
      _error(conn, 'الغرفة تسكّرت. اعمل غرفة جديدة.');
      return;
    }
    final id = room.rejoin('${message['token'] ?? ''}', _nameOf(message));
    if (id == null) {
      _error(conn, 'ما لقيناش بلاصتك. يمكن فاتت أكثر من 10 دقايق.');
      return;
    }
    for (final other in _connections.values.toList()) {
      if (!identical(other, conn) &&
          other.loupCode == code &&
          other.playerId == id) {
        _connections.remove(other.socket);
        other
          ..playerId = null
          ..loupCode = null;
        other.socket.close();
      }
    }
    conn
      ..playerId = id
      ..loupCode = code;
    _send(conn, {
      't': 'welcome',
      'you': id,
      'code': code,
      'token': room.seat(id)?.token,
      'game': 'loup',
    });
    _loupBroadcast(room);
  }

  void _loupStart(_Connection conn) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (!room.start(conn.playerId!, DateTime.now())) {
      _error(conn,
          'ما تنجّمش تبدا: لازم 6 لاعبين على الأقل، وصاحب الغرفة برك يبدا.');
      return;
    }
    _loupBroadcast(room);
  }

  void _loupReady(_Connection conn) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (room.markReady(conn.playerId!, DateTime.now())) _loupBroadcast(room);
  }

  void _loupAct(_Connection conn, Object? raw) {
    final room = _loupRoomOf(conn);
    if (room == null || raw is! Map) return;
    final action = <String, dynamic>{
      for (final e in raw.entries) '${e.key}': e.value,
    };
    if (room.act(conn.playerId!, action, DateTime.now())) {
      _loupBroadcast(room);
    }
  }

  void _loupVote(_Connection conn, String target) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (room.vote(conn.playerId!, target, DateTime.now())) {
      _loupBroadcast(room);
    }
  }

  void _loupHunter(_Connection conn, Object? raw) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    final target = raw == null ? null : '$raw';
    if (room.hunterShoot(conn.playerId!, target, DateTime.now())) {
      _loupBroadcast(room);
    }
  }

  void _loupSkip(_Connection conn) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (room.skipDiscussion(conn.playerId!, DateTime.now())) {
      _loupBroadcast(room);
    }
  }

  void _loupAgain(_Connection conn) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (room.again(conn.playerId!)) _loupBroadcast(room);
  }

  LoupRoom? _loupRoomOf(_Connection conn) {
    final code = conn.loupCode;
    if (code == null) return null;
    return _loupRooms[code];
  }

  void _tick() {
    final now = DateTime.now();
    for (final conn in _connections.values.toList()) {
      if (now.difference(conn.lastSeen) > const Duration(seconds: 90)) {
        _drop(conn);
        conn.socket.close();
      }
    }
    for (final room in _rooms.values.toList()) {
      if (room.tick(now)) _broadcast(room);
      if (room.isEmpty) {
        _rooms.remove(room.code);
        _stateDirty = true;
      }
    }
    for (final room in _loupRooms.values.toList()) {
      if (room.tick(now)) _loupBroadcast(room);
      if (room.isEmpty) {
        _loupRooms.remove(room.code);
        _stateDirty = true;
      }
    }
  }

  Future<void> _loadState() async {
    final store = _store;
    if (store == null) return;
    try {
      final payload = await store.read();
      if (payload == null) return;
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return;
      final now = DateTime.now();
      final version = (decoded['version'] as num?)?.toInt() ?? 1;
      final classicRaw = version >= 2 ? decoded['rooms'] : null;
      final loupRaw = version >= 2 ? decoded['loupRooms'] : decoded['rooms'];
      if (classicRaw is List) {
        for (final raw in classicRaw) {
          if (raw is! Map) continue;
          try {
            final room = RoomEngine.fromJson(
              Map<String, dynamic>.from(raw),
              random: _random,
            );
            if (room == null) continue;
            room.resume(now);
            _rooms[room.code] = room;
            _bumpNextPlayer(room.seats.map((s) => s.id));
          } on Object catch (error) {
            stderr.writeln('غرفة شكون ما ترجّعتش: $error');
          }
        }
      }
      if (loupRaw is List) {
        for (final raw in loupRaw) {
          if (raw is! Map) continue;
          try {
            final room = LoupRoom.fromJson(
              Map<String, dynamic>.from(raw),
              random: _random,
            );
            room.resume(now);
            _loupRooms[room.code] = room;
            _bumpNextPlayer(room.seats.map((s) => s.id));
          } on Object catch (error) {
            stderr.writeln('غرفة ذيب ما ترجّعتش: $error');
          }
        }
      }
      if (_rooms.isNotEmpty || _loupRooms.isNotEmpty) {
        stdout.writeln(
          'رجّعنا ${_rooms.length} غرفة شكون و ${_loupRooms.length} غرفة ذيب '
          'من ${store.kind}',
        );
      }
    } on Object catch (error) {
      stderr.writeln('تحميل snapshot فشل: $error');
    }
  }

  Future<void> _saveState() async {
    final store = _store;
    if (store == null) return;
    _stateDirty = false;
    try {
      final payload = jsonEncode({
        'version': 2,
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'rooms': [for (final room in _rooms.values) room.toJson()],
        'loupRooms': [
          for (final room in _loupRooms.values) room.toJson(),
        ],
      });
      await store.write(payload);
    } on Object catch (error) {
      _stateDirty = true;
      stderr.writeln('حفظ snapshot فشل: $error');
    }
  }

  void _broadcast(RoomEngine room) {
    _stateDirty = true;
    final now = DateTime.now();
    for (final conn in _connections.values.toList()) {
      if (conn.code != room.code || conn.playerId == null) continue;
      _send(conn, room.snapshotFor(conn.playerId!, now));
    }
  }

  void _loupBroadcast(LoupRoom room) {
    _stateDirty = true;
    final now = DateTime.now();
    for (final conn in _connections.values.toList()) {
      if (conn.loupCode != room.code || conn.playerId == null) continue;
      _send(conn, room.snapshotFor(conn.playerId!, now));
    }
  }

  void _bumpNextPlayer(Iterable<String> ids) {
    for (final id in ids) {
      final number = int.tryParse(id.replaceFirst('p', ''));
      if (number != null && number >= _nextPlayer) {
        _nextPlayer = number + 1;
      }
    }
  }

  void _send(_Connection conn, Map<String, dynamic> message) {
    try {
      conn.socket.add(jsonEncode(message));
    } on StateError {
      _drop(conn);
    }
  }

  void _error(_Connection conn, String message) {
    _send(conn, {'t': 'error', 'message': message});
  }

  void _drop(_Connection conn) {
    _connections.remove(conn.socket);
    final code = conn.code;
    final id = conn.playerId;
    if (code != null && id != null) {
      final room = _rooms[code];
      if (room != null) {
        final stillConnected = _connections.values
            .any((other) => other.code == code && other.playerId == id);
        if (!stillConnected && room.markOffline(id, DateTime.now())) {
          _broadcast(room);
        }
      }
    }
    final loupCode = conn.loupCode;
    if (loupCode == null || id == null) return;
    final loup = _loupRooms[loupCode];
    if (loup == null) return;
    final stillConnected = _connections.values
        .any((other) => other.loupCode == loupCode && other.playerId == id);
    if (stillConnected) return;
    if (loup.markOffline(id, DateTime.now())) {
      _loupBroadcast(loup);
    }
  }

  Future<void> close() async {
    _ticker?.cancel();
    _snapshotTimer?.cancel();
    if (_stateDirty) await _saveState();
    for (final socket in _connections.keys.toList()) {
      await socket.close();
    }
    _connections.clear();
    _rooms.clear();
    _loupRooms.clear();
    await _store?.close();
    await _http.close(force: true);
  }
}

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final host = Platform.environment['HOST'] ?? '127.0.0.1';
  final server = await OnlineServer.start(host: host, port: port);
  stdout.writeln('قعدة أونلاين يخدم على ws://$host:${server.port}');
  stdout.writeln('الصحة: http://$host:${server.port}/health');
  for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
    try {
      signal.watch().listen(
        (_) async {
          stdout.writeln('نسكّرو…');
          await server.close();
          exit(0);
        },
        onError: (Object _) {},
      );
    } on Object {
      // ويندوز ما يدعمش sigterm: النشر في Docker ياخذ sigint عادي.
    }
  }
}
