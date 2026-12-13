// سيرفر «برّا السالفة» أونلاين.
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

class _Connection {
  _Connection(this.socket);

  final WebSocket socket;
  String? playerId;
  String? code;
  DateTime lastSeen = DateTime.now();
}

class OnlineServer {
  OnlineServer._(this._http, this._random);

  final HttpServer _http;
  final Random _random;
  final Map<String, RoomEngine> _rooms = {};
  final Map<WebSocket, _Connection> _connections = {};
  Timer? _ticker;
  int _nextPlayer = 1;

  static Future<OnlineServer> start({
    String host = '127.0.0.1',
    int port = 8080,
  }) async {
    final http = await HttpServer.bind(host, port);
    final server = OnlineServer._(http, Random());
    server._ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => server._tick(),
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
            'version': 2,
            'rooms': _rooms.length,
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
      case 'vote':
        _vote(conn, '${message['target'] ?? ''}');
      case 'ping':
        _send(conn, {'t': 'pong'});
      default:
        _error(conn, 'طلب ما نعرفوهش');
    }
  }

  String _nameOf(Map<String, dynamic> message) {
    final name = '${message['name'] ?? ''}'.trim();
    if (name.isEmpty) return 'لاعب';
    return name.length > 16 ? name.substring(0, 16) : name;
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

  void _join(_Connection conn, String name, String code) {
    if (conn.playerId != null) return;
    final room = _rooms[code.trim()];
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

  RoomEngine? _roomOf(_Connection conn) {
    final code = conn.code;
    if (code == null) return null;
    return _rooms[code];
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
      if (room.isEmpty) _rooms.remove(room.code);
    }
  }

  void _broadcast(RoomEngine room) {
    final now = DateTime.now();
    for (final conn in _connections.values.toList()) {
      if (conn.code != room.code || conn.playerId == null) continue;
      _send(conn, room.snapshotFor(conn.playerId!, now));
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
    if (code == null || id == null) return;
    final room = _rooms[code];
    if (room == null) return;
    if (room.markOffline(id, DateTime.now())) {
      _broadcast(room);
    }
  }

  Future<void> close() async {
    _ticker?.cancel();
    for (final socket in _connections.keys.toList()) {
      await socket.close();
    }
    _connections.clear();
    _rooms.clear();
    await _http.close(force: true);
  }
}

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final host = Platform.environment['HOST'] ?? '127.0.0.1';
  final server = await OnlineServer.start(host: host, port: port);
  stdout.writeln('قعدة أونلاين يخدم على ws://$host:${server.port}');
  stdout.writeln('الصحة: http://$host:${server.port}/health');
  ProcessSignal.sigint.watch().listen((_) async {
    stdout.writeln('نسكّرو…');
    await server.close();
    exit(0);
  });
}
