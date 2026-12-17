// سيرفر قعدة أونلاين: «شكون ما يعرفش؟» و«ذيب في الحومة».
//
// التشغيل:
//   dart run bin/server.dart
//   PORT=8080 HOST=0.0.0.0 dart run bin/server.dart
//
// بلا حزم زايدة: dart:io برك. السيرفر هو الحكم: كل رسالة تتثبّت
// (حجم/نوع/حدود/معدّل) قبل ما توصل للمحرّكات، والأسرار تتبعث
// لكل لاعب على قدّو من snapshotFor في qaada_core.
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
/// 6: تصليب: حدود/معدّلات، رجوع بالتوكن برك، أسرار ما تتسرّبش،
///    خطوات ليل صامتة، و/health يعلن حالة الحفظ بالحق.
/// 7: أكواد الغرف 6 أرقام (مع قبول 4 أرقام للغرف القديمة)، وصوت راوي
///    «ذيب في الحومة» بالدارجة التونسية.
const int protocolVersion = 7;

/// أقدم نسخة عميل مقبولة. العميل اللي يعلن نسخة خارج المجال
/// ياخذ خطأ واضح ويتسكّر، بدل ما يلعب بنصّ بروتوكول.
const int minClientVersion = 6;

/// أقصى إطار WebSocket خام نقبلو من العميل (JSON + framing).
const int maxFrameBytes = 64 * 1024;

/// حدود الحماية. القيم الافتراضية مرخية للعب العادي (حفلة كاملة
/// وراء نفس الـNAT، رجوع جماعي بعد انقطاع) وضيّقة على الإساءة.
class ServerLimits {
  const ServerLimits({
    this.maxMessageBytes = 16 * 1024,
    this.maxRooms = 500,
    this.maxConnections = 2000,
    this.maxConnectionsPerIp = 64,
    this.connectionAttemptsPerMinute = 180,
    this.roomCreationsPerHourPerIp = 60,
    this.joinFailuresPerWindow = 15,
    this.joinFailureWindow = const Duration(minutes: 5),
    this.messagesBurst = 40,
    this.messagesPerSecond = 15,
    this.maxViolations = 25,
    this.trustProxy = false,
    this.allowedOrigins = const {},
  });

  final int maxMessageBytes;
  final int maxRooms;
  final int maxConnections;
  final int maxConnectionsPerIp;
  final int connectionAttemptsPerMinute;
  final int roomCreationsPerHourPerIp;

  /// محاولات انضمام/رجوع فاشلة من نفس الـIP قبل الحظر المؤقت:
  /// كود الغرفة 4 أرقام، فالتخمّن لازم يولي بطيء برشا.
  final int joinFailuresPerWindow;
  final Duration joinFailureWindow;
  final int messagesBurst;
  final double messagesPerSecond;
  final int maxViolations;

  /// وراء بروكسي موثوق (Render) نقراو X-Forwarded-For، وإلا أي
  /// عميل ينجّم يزوّر الـIP ويهرب من الحدود.
  final bool trustProxy;

  /// أصول المتصفّح المسموحة لفتح WebSocket. التطبيق أصلي وما يبعثش
  /// `Origin`، فأي `Origin` جاي من متصفّح = صفحة ويب تحاول تتصل
  /// بالسيرفر. الافتراضي: مسكّر الكل. `*` معناها اسمح بالكل.
  final Set<String> allowedOrigins;

  factory ServerLimits.fromEnv(Map<String, String> env) {
    int readInt(String key, int fallback) {
      final value = int.tryParse(env[key] ?? '');
      return value == null || value <= 0 ? fallback : value;
    }

    final origins = (env['QAADA_ALLOWED_ORIGINS'] ?? '')
        .split(',')
        .map((origin) => origin.trim().toLowerCase())
        .where((origin) => origin.isNotEmpty)
        .toSet();

    return ServerLimits(
      maxRooms: readInt('QAADA_MAX_ROOMS', 500),
      maxConnections: readInt('QAADA_MAX_CONNECTIONS', 2000),
      trustProxy: env['QAADA_TRUST_PROXY'] == '1',
      allowedOrigins: origins,
    );
  }
}

class _Connection {
  _Connection(this.socket, this.ip, this.limits)
      : tokens = limits.messagesBurst.toDouble();

  final WebSocket socket;
  final String ip;
  final ServerLimits limits;
  String? playerId;
  String? code;
  String? loupCode;
  DateTime lastSeen = DateTime.now();
  final DateTime connectedAt = DateTime.now();
  double tokens;
  DateTime tokensAt = DateTime.now();
  int violations = 0;
  bool closed = false;

  bool get inRoom => playerId != null;

  /// دلو رموز: انفجار قصير مسموح، فيضان متواصل لا.
  bool takeToken(DateTime now) {
    final elapsed = now.difference(tokensAt).inMilliseconds / 1000.0;
    tokensAt = now;
    tokens = min(
      limits.messagesBurst.toDouble(),
      tokens + elapsed * limits.messagesPerSecond,
    );
    if (tokens < 1) return false;
    tokens -= 1;
    return true;
  }
}

class OnlineServer {
  OnlineServer._(this._http, this._random, this.limits);

  final HttpServer _http;
  final Random _random;
  final ServerLimits limits;
  final Map<String, RoomEngine> _rooms = {};
  final Map<String, LoupRoom> _loupRooms = {};
  final Map<WebSocket, _Connection> _connections = {};
  final Map<String, List<DateTime>> _connectAttempts = {};
  final Map<String, List<DateTime>> _creations = {};
  final Map<String, List<DateTime>> _joinFailures = {};
  final DateTime _startedAt = DateTime.now();
  Timer? _ticker;
  Timer? _snapshotTimer;

  /// مخزن حالة الغرف (ملف ولا Upstash). null معناها الحفظ مسكّر.
  StateStore? _store;
  bool _stateDirty = false;
  bool _saving = false;

  /// عدد مرات فشل الحفظ المتتالية (للتراجع الأسّي).
  int _saveRetries = 0;
  Timer? _saveRetryTimer;
  bool _closed = false;
  int _nextPlayer = 1;

  static Future<OnlineServer> start({
    String host = '127.0.0.1',
    int port = 8080,
    StateStore? store,
    bool useEnvStore = true,
    ServerLimits? limits,
    Random? random,
  }) async {
    final http = await HttpServer.bind(host, port);
    final server = OnlineServer._(
      http,
      // التوكنات وأكواد الغرف والأدوار لازم ما يتخمّنوش.
      random ?? Random.secure(),
      limits ?? ServerLimits.fromEnv(Platform.environment),
    );
    server._store = useEnvStore ? (store ?? stateStoreFromEnv()) : store;
    final warning = server._store?.warning;
    if (warning != null) server._log('storage_warning', {'warning': warning});
    await server._loadState();
    server._ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => server._tick(),
    );
    server._snapshotTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        if (server._stateDirty) unawaited(server._saveState());
      },
    );
    server._listen();
    server._log('started', {
      'port': server.port,
      'version': protocolVersion,
      'storage': server._store?.kind ?? 'off',
      'rooms': server._rooms.length + server._loupRooms.length,
    });
    return server;
  }

  int get port => _http.port;
  int get roomCount => _rooms.length;
  int get loupRoomCount => _loupRooms.length;

  /// للاختبارات: يزرع غرفة قديمة بكود 4 أرقام باش نتأكدو إن الانضمام
  /// والرجوع مازالو يقبلوها. موش للاستعمال في الإنتاج.
  String seedLegacyRoom(String code) {
    final id = 'p${_nextPlayer++}';
    _rooms[code] = RoomEngine(
      code: code,
      hostId: id,
      hostName: 'قديم',
      random: _random,
    );
    return code;
  }
  int get connectionCount => _connections.length;

  /// لوغ منظّم JSON بلا أسرار: لا أكواد غرف، لا توكنات، لا أسماء.
  void _log(String event, [Map<String, Object?> fields = const {}]) {
    stdout.writeln(jsonEncode({
      'ts': DateTime.now().toUtc().toIso8601String(),
      'event': event,
      ...fields,
    }));
  }

  void _listen() {
    _http.listen((request) async {
      try {
        await _handleRequest(request);
      } on Object catch (error) {
        _log('request_error', {'error': '$error'});
        try {
          request.response.statusCode = HttpStatus.internalServerError;
          await request.response.close();
        } on Object {
          // الجواب تسكّر قبل: ما فماش ما يتعمل.
        }
      }
    });
  }

  String _ipOf(HttpRequest request) {
    if (limits.trustProxy) {
      // البروكسي (Render) يزيد الـIP الحقيقي في آخر القائمة. أول عنصر
      // يكتبو العميل بيدو، فكان قريناه نخلّيو أي واحد يزوّر IP ويهرب
      // من الحدود. آخر عنصر هو اللي يثبتو البروكسي.
      final forwarded =
          request.headers.value('x-forwarded-for')?.split(',').last.trim();
      if (forwarded != null && forwarded.isNotEmpty) return forwarded;
    }
    return request.connectionInfo?.remoteAddress.address ?? 'unknown';
  }

  bool _originAllowed(HttpRequest request) {
    final origin = request.headers.value('origin')?.trim().toLowerCase();
    // التطبيق الأصلي (Dart) ما يبعثش Origin. غيابو = مسموح.
    if (origin == null || origin.isEmpty) return true;
    if (limits.allowedOrigins.contains('*')) return true;
    return limits.allowedOrigins.contains(origin);
  }

  Future<void> _handleRequest(HttpRequest request) async {
    if (request.uri.path == '/health') {
      final store = _store;
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({
          'ok': true,
          'version': protocolVersion,
          'minClientVersion': minClientVersion,
          'features': [
            'voteTiming',
            'lastChanceGuess',
            'rejoin',
            'loup',
            'hardening',
          ],
          'rooms': _rooms.length + _loupRooms.length,
          'impostorRooms': _rooms.length,
          'loupRooms': _loupRooms.length,
          'persistence': store != null,
          'storage': store?.kind ?? 'off',
          'storageConfigured': store?.configuredKind ?? 'off',
          'storageDegraded': store?.degraded ?? false,
          if (store?.warning != null) 'storageWarning': store!.warning,
          'lastSaveAt': store?.lastSuccessAt?.toUtc().toIso8601String(),
          'lastSaveErrorAt': store?.lastErrorAt?.toUtc().toIso8601String(),
          'players': _connections.length,
          'memoryMb': (ProcessInfo.currentRss / (1024 * 1024)).round(),
          'uptimeSeconds': DateTime.now().difference(_startedAt).inSeconds,
        }));
      await request.response.close();
      return;
    }
    if (WebSocketTransformer.isUpgradeRequest(request)) {
      if (!_originAllowed(request)) {
        request.response
          ..statusCode = HttpStatus.forbidden
          ..write('origin not allowed');
        await request.response.close();
        return;
      }
      final ip = _ipOf(request);
      if (!_admitConnection(ip)) {
        request.response
          ..statusCode = HttpStatus.tooManyRequests
          ..write('too many connections');
        await request.response.close();
        return;
      }
      final socket = await WebSocketTransformer.upgrade(
        request,
        // Dart يقبل بلا سقف افتراضياً ويبفّر الإطار الكل قبل ما يوصل
        // لفحص الحجم في `_onMessage`؛ هالسقف يرفض الإطار الكبير فوراً.
        compression: CompressionOptions.compressionOff,
        maxPayloadLength: maxFrameBytes,
      );
      _onSocket(socket, ip);
      return;
    }
    request.response
      ..statusCode = HttpStatus.notFound
      ..write('qaada online server');
    await request.response.close();
  }

  bool _admitConnection(String ip) {
    if (_connections.length >= limits.maxConnections) return false;
    final perIp = _connections.values.where((c) => c.ip == ip).length;
    if (perIp >= limits.maxConnectionsPerIp) return false;
    final now = DateTime.now();
    final attempts = _prune(
      _connectAttempts.putIfAbsent(ip, () => []),
      now,
      const Duration(minutes: 1),
    );
    if (attempts.length >= limits.connectionAttemptsPerMinute) return false;
    attempts.add(now);
    return true;
  }

  List<DateTime> _prune(
    List<DateTime> list,
    DateTime now,
    Duration window,
  ) {
    list.removeWhere((t) => now.difference(t) > window);
    return list;
  }

  void _onSocket(WebSocket socket, String ip) {
    // نبض على مستوى البروتوكول: الاتصال الصامت الميت يتسكّر وحدو.
    socket.pingInterval = const Duration(seconds: 30);
    final conn = _Connection(socket, ip, limits);
    _connections[socket] = conn;
    socket.listen(
      (raw) => _onMessage(conn, raw),
      onDone: () => _drop(conn),
      onError: (Object _) => _drop(conn),
      cancelOnError: true,
    );
    // سقف الإطار محطوط في `WebSocketTransformer.upgrade`
    // (`maxPayloadLength`) — ما فماش setters على `WebSocket` نفسها.
    // ملاحظة: `dart:io` ما تكشفش `bufferedAmount`، فالحماية من عميل
    // ما يقراش هي حد الإطار + النبض + تسكير الاتصال الصامت.
  }

  void _violate(_Connection conn, String message, {String? code}) {
    conn.violations++;
    _error(conn, message, code: code);
    if (conn.violations >= limits.maxViolations) {
      _log('connection_closed_violations', {'violations': conn.violations});
      unawaited(conn.socket.close(WebSocketStatus.policyViolation));
      _drop(conn);
    }
  }

  void _onMessage(_Connection conn, dynamic raw) {
    if (conn.closed) return;
    final now = DateTime.now();
    conn.lastSeen = now;
    try {
      if (!conn.takeToken(now)) {
        _violate(conn, 'برشا رسائل في وقت قصير. ريّض شوية.',
            code: 'rateLimited');
        return;
      }
      if (raw is! String) {
        _violate(conn, 'الرسالة لازم تكون نص JSON.', code: 'badMessage');
        return;
      }
      if (raw.length > limits.maxMessageBytes) {
        _violate(conn, 'الرسالة كبيرة برشا.', code: 'tooLarge');
        return;
      }
      Map<String, dynamic> message;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) {
          _violate(conn, 'الرسالة ما تفهمتش', code: 'badMessage');
          return;
        }
        message = decoded;
      } on FormatException {
        _violate(conn, 'الرسالة ما تفهمتش', code: 'badMessage');
        return;
      }
      final type = message['t'];
      if (type is! String || type.length > 32) {
        _violate(conn, 'طلب ما نعرفوهش', code: 'badMessage');
        return;
      }
      switch (type) {
        case 'create':
          if (_checkVersion(conn, message)) {
            _create(conn, _nameOf(conn, message));
          }
        case 'join':
          if (_checkVersion(conn, message)) {
            _join(conn, _nameOf(conn, message), message);
          }
        case 'start':
          _start(conn);
        case 'ready':
          _ready(conn);
        case 'rejoin':
          if (_checkVersion(conn, message)) _rejoin(conn, message);
        case 'skip':
          _skip(conn);
        case 'voteTiming':
          _voteTiming(conn, message['timing']);
        case 'vote':
          _vote(conn, _strField(conn, message, 'target', max: 32));
        case 'guess':
          _guess(conn, _strField(conn, message, 'value', max: 128));
        case 'loupCreate':
          if (_checkVersion(conn, message)) {
            _loupCreate(conn, _nameOf(conn, message));
          }
        case 'loupJoin':
          if (_checkVersion(conn, message)) {
            _loupJoin(conn, _nameOf(conn, message), message);
          }
        case 'loupRejoin':
          if (_checkVersion(conn, message)) _loupRejoin(conn, message);
        case 'loupStart':
          _loupStart(conn);
        case 'loupSettings':
          _loupSettings(conn, message['settings']);
        case 'loupReady':
          _loupReady(conn);
        case 'loupAct':
          _loupAct(conn, message['action']);
        case 'loupVote':
          _loupVote(conn, _strField(conn, message, 'target', max: 32));
        case 'loupHunter':
          _loupHunter(conn, message['target']);
        case 'loupSkip':
          _loupSkip(conn);
        case 'loupAgain':
          _loupAgain(conn);
        case 'loupLeave':
          _loupLeave(conn);
        case 'ping':
          _send(conn, {'t': 'pong'});
        default:
          _violate(conn, 'طلب ما نعرفوهش', code: 'unknownType');
      }
    } on Object catch (error) {
      // رسالة خبيثة ما لازمش تطيّح السيرفر ولا تفسد غرفة.
      _log('message_error', {'error': '$error'});
      _error(conn, 'صار غلط في السيرفر. عاود جرّب.', code: 'serverError');
    }
  }

  /// نسخة العميل: غايبة = عميل قديم مقبول، معلنة وخارج المجال = رفض واضح.
  bool _checkVersion(_Connection conn, Map<String, dynamic> message) {
    final raw = message['v'];
    if (raw == null) return true;
    if (raw is num &&
        raw.toInt() >= minClientVersion &&
        raw.toInt() <= protocolVersion) {
      return true;
    }
    _error(
      conn,
      'نسخة التطبيق ما توافقش السيرفر (بروتوكول $raw مقابل '
      '$protocolVersion). حدّث التطبيق وعاود.',
      code: 'versionMismatch',
    );
    unawaited(conn.socket.close(WebSocketStatus.policyViolation));
    _drop(conn);
    return false;
  }

  /// حقل نصّي متثبّت: نوع غالط ولا طويل برشا = مخالفة وnull.
  String? _strField(
    _Connection conn,
    Map<String, dynamic> message,
    String key, {
    required int max,
  }) {
    final value = message[key];
    if (value == null) return null;
    if (value is! String || value.length > max) {
      _violate(conn, 'حقل $key غالط.', code: 'badField');
      return null;
    }
    return value;
  }

  String? _nameOf(_Connection conn, Map<String, dynamic> message) {
    final raw = _strField(conn, message, 'name', max: 64);
    if (raw == null) return null;
    // نحّي حروف التحكّم، وحدّد الطول المعروض.
    final cleaned = raw.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), '').trim();
    if (cleaned.isEmpty) return 'لاعب';
    final runes = cleaned.runes.toList();
    return runes.length > 16 ? String.fromCharCodes(runes.take(16)) : cleaned;
  }

  String? _codeOf(_Connection conn, Map<String, dynamic> message) {
    final raw = _strField(conn, message, 'code', max: 16);
    if (raw == null) return null;
    final code = raw.trim();
    // 6 أرقام هو الشكل الجديد؛ 4 أرقام للغرف القديمة اللي في snapshots.
    return RegExp(r'^\d{4}(\d{2})?$').hasMatch(code) ? code : '';
  }

  bool _joinBlocked(_Connection conn) {
    final now = DateTime.now();
    final failures = _prune(
      _joinFailures[conn.ip] ?? <DateTime>[],
      now,
      limits.joinFailureWindow,
    );
    return failures.length >= limits.joinFailuresPerWindow;
  }

  void _recordJoinFailure(_Connection conn) {
    final now = DateTime.now();
    final failures = _prune(
      _joinFailures.putIfAbsent(conn.ip, () => []),
      now,
      limits.joinFailureWindow,
    );
    failures.add(now);
    if (failures.length == limits.joinFailuresPerWindow) {
      _log('join_bruteforce_blocked', {'failures': failures.length});
    }
  }

  bool _canCreateRoom(_Connection conn) {
    if (_rooms.length + _loupRooms.length >= limits.maxRooms) {
      _error(conn, 'السيرفر عامر توّا. عاود بعد شوية.', code: 'serverFull');
      return false;
    }
    final now = DateTime.now();
    final creations = _prune(
      _creations.putIfAbsent(conn.ip, () => []),
      now,
      const Duration(hours: 1),
    );
    if (creations.length >= limits.roomCreationsPerHourPerIp) {
      _error(conn, 'عملت برشا غرف. عاود بعد شوية.', code: 'rateLimited');
      return false;
    }
    creations.add(now);
    return true;
  }

  String _newCode() {
    String code;
    do {
      // 6 أرقام: 900 ألف احتمال بدل 9 آلاف. 4 أرقام كان ينجّم يتخمّن
      // بـ15 محاولة/5 دقايق لكل IP — 6 أرقام تخلي التخمين بلا معنى.
      code = '${100000 + _random.nextInt(900000)}';
      // الكود فريد بين اللعبتين باش الانضمام ما يتلخبطش.
    } while (_rooms.containsKey(code) || _loupRooms.containsKey(code));
    return code;
  }

  bool _alreadyInRoom(_Connection conn) {
    if (!conn.inRoom) return false;
    _error(conn, 'إنت ديجا في غرفة.', code: 'alreadyInRoom');
    return true;
  }

  void _welcome(_Connection conn, String id, String code, String? token,
      {bool loup = false}) {
    _send(conn, {
      't': 'welcome',
      'you': id,
      'code': code,
      'token': token,
      'version': protocolVersion,
      if (loup) 'game': 'loup',
    });
  }

  // --- غرف «شكون ما يعرفش؟» ---

  void _create(_Connection conn, String? name) {
    if (name == null || _alreadyInRoom(conn)) return;
    if (!_canCreateRoom(conn)) return;
    final code = _newCode();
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
    _welcome(conn, id, code, room.seat(id)?.token);
    _broadcast(room);
  }

  void _join(_Connection conn, String? name, Map<String, dynamic> message) {
    if (name == null || _alreadyInRoom(conn)) return;
    if (_joinBlocked(conn)) {
      _error(conn, 'برشا محاولات غالطة. عاود بعد شوية.', code: 'rateLimited');
      return;
    }
    final code = _codeOf(conn, message);
    final room = code == null || code.isEmpty ? null : _rooms[code];
    if (room == null) {
      _recordJoinFailure(conn);
      _error(conn, 'الغرفة ما موجودةش. راجع الكود.', code: 'noRoom');
      return;
    }
    if (room.phase != RoomPhase.lobby) {
      _error(conn, 'اللعبة بدات. تسنّى الدور الجاي.', code: 'started');
      return;
    }
    if (room.seats.length >= RoomEngine.maxPlayers) {
      _error(conn, 'الغرفة عامرة (8 لاعبين).', code: 'full');
      return;
    }
    final id = 'p${_nextPlayer++}';
    if (!room.join(id, name)) {
      _error(conn, 'الاسم مستعمل في الغرفة. بدّلو شوية.', code: 'nameTaken');
      return;
    }
    conn
      ..playerId = id
      ..code = code;
    _welcome(conn, id, code!, room.seat(id)?.token);
    _broadcast(room);
  }

  void _rejoin(_Connection conn, Map<String, dynamic> message) {
    if (_alreadyInRoom(conn)) return;
    if (_joinBlocked(conn)) {
      _error(conn, 'برشا محاولات غالطة. عاود بعد شوية.', code: 'rateLimited');
      return;
    }
    final code = _codeOf(conn, message);
    final room = code == null || code.isEmpty ? null : _rooms[code];
    if (room == null) {
      _recordJoinFailure(conn);
      _error(conn, 'الغرفة تسكّرت. اعمل غرفة جديدة.', code: 'noRoom');
      return;
    }
    final token = _strField(conn, message, 'token', max: 128);
    final id = token == null ? null : room.rejoin(token, '');
    if (id == null) {
      _recordJoinFailure(conn);
      _error(conn, 'ما لقيناش بلاصتك. يمكن فاتت أكثر من 10 دقايق.',
          code: 'noSeat');
      return;
    }
    _kickDuplicate(conn, code!, id, loup: false);
    conn
      ..playerId = id
      ..code = code;
    _welcome(conn, id, code, room.seat(id)?.token);
    _broadcast(room);
  }

  /// اتصال قديم لنفس البلاصة يتسكّر باش ما يعلّمش اللاعب offline
  /// كي يتسكّر وحدو بعد الرجوع، وما يبقاش زوز سوكيتات لبلاصة وحدة.
  void _kickDuplicate(_Connection conn, String code, String id,
      {required bool loup}) {
    for (final other in _connections.values.toList()) {
      if (identical(other, conn) || other.playerId != id) continue;
      if (loup ? other.loupCode != code : other.code != code) continue;
      _connections.remove(other.socket);
      other
        ..closed = true
        ..playerId = null
        ..code = null
        ..loupCode = null;
      unawaited(other.socket.close());
    }
  }

  void _start(_Connection conn) {
    final room = _roomOf(conn);
    if (room == null) return;
    final ok = room.start(conn.playerId!, impostorWords, DateTime.now());
    if (!ok) {
      _error(conn,
          'ما تنجّمش تبدا اللعبة. لازم 3 لاعبين متصلين على الأقل، وصاحب الغرفة برك يبدا.');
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

  void _vote(_Connection conn, String? target) {
    final room = _roomOf(conn);
    if (room == null || target == null) return;
    if (room.vote(conn.playerId!, target, DateTime.now())) {
      _broadcast(room);
    }
  }

  void _voteTiming(_Connection conn, Object? timing) {
    final room = _roomOf(conn);
    if (room == null) return;
    if (timing is! String || timing.length > 32) {
      _violate(conn, 'توقيت غالط.', code: 'badField');
      return;
    }
    if (room.setVoteTiming(conn.playerId!, VoteTiming.fromWire(timing))) {
      _broadcast(room);
    } else {
      _error(conn,
          'توقيت التصويت يتبدّل قبل ما تبدا اللعبة، وصاحب الغرفة برك يبدّلو.');
    }
  }

  void _guess(_Connection conn, String? value) {
    final room = _roomOf(conn);
    if (room == null || value == null) return;
    if (room.submitGuess(conn.playerId!, value)) {
      _broadcast(room);
    }
  }

  RoomEngine? _roomOf(_Connection conn) {
    final code = conn.code;
    if (code == null || conn.playerId == null) return null;
    return _rooms[code];
  }

  // --- غرف «ذيب في الحومة» ---

  void _loupCreate(_Connection conn, String? name) {
    if (name == null || _alreadyInRoom(conn)) return;
    if (!_canCreateRoom(conn)) return;
    final code = _newCode();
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
    _welcome(conn, id, code, room.seat(id)?.token, loup: true);
    _loupBroadcast(room);
  }

  void _loupJoin(_Connection conn, String? name, Map<String, dynamic> message) {
    if (name == null || _alreadyInRoom(conn)) return;
    if (_joinBlocked(conn)) {
      _error(conn, 'برشا محاولات غالطة. عاود بعد شوية.', code: 'rateLimited');
      return;
    }
    final code = _codeOf(conn, message);
    final room = code == null || code.isEmpty ? null : _loupRooms[code];
    if (room == null) {
      _recordJoinFailure(conn);
      _error(conn, 'الغرفة ما موجودةش. راجع الكود.', code: 'noRoom');
      return;
    }
    if (room.phase != LoupPhase.lobby) {
      _error(conn, 'اللعبة بدات. تسنّى الدور الجاي.', code: 'started');
      return;
    }
    if (room.seats.length >= LoupRoom.maxPlayers) {
      _error(conn, 'الغرفة عامرة (${LoupRoom.maxPlayers} لاعب).', code: 'full');
      return;
    }
    final id = 'p${_nextPlayer++}';
    if (!room.join(id, name)) {
      _error(conn, 'الاسم مستعمل في الغرفة. بدّلو شوية.', code: 'nameTaken');
      return;
    }
    conn
      ..playerId = id
      ..loupCode = code;
    _welcome(conn, id, code!, room.seat(id)?.token, loup: true);
    _loupBroadcast(room);
  }

  void _loupRejoin(_Connection conn, Map<String, dynamic> message) {
    if (_alreadyInRoom(conn)) return;
    if (_joinBlocked(conn)) {
      _error(conn, 'برشا محاولات غالطة. عاود بعد شوية.', code: 'rateLimited');
      return;
    }
    final code = _codeOf(conn, message);
    final room = code == null || code.isEmpty ? null : _loupRooms[code];
    if (room == null) {
      _recordJoinFailure(conn);
      _error(conn, 'الغرفة تسكّرت. اعمل غرفة جديدة.', code: 'noRoom');
      return;
    }
    final token = _strField(conn, message, 'token', max: 128);
    final id = token == null ? null : room.rejoin(token, '');
    if (id == null) {
      _recordJoinFailure(conn);
      _error(conn, 'ما لقيناش بلاصتك. يمكن فاتت أكثر من 10 دقايق.',
          code: 'noSeat');
      return;
    }
    _kickDuplicate(conn, code!, id, loup: true);
    conn
      ..playerId = id
      ..loupCode = code;
    _welcome(conn, id, code, room.seat(id)?.token, loup: true);
    _loupBroadcast(room);
  }

  void _loupStart(_Connection conn) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (!room.start(conn.playerId!, DateTime.now())) {
      _error(conn,
          'ما تنجّمش تبدا: لازم 6 لاعبين متصلين على الأقل، وصاحب الغرفة برك يبدا.');
      return;
    }
    _loupBroadcast(room);
  }

  void _loupReady(_Connection conn) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (room.markReady(conn.playerId!, DateTime.now())) _loupBroadcast(room);
  }

  void _loupSettings(_Connection conn, Object? raw) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (raw is! Map || raw.length > 8) {
      _violate(conn, 'إعدادات غالطة.', code: 'badField');
      return;
    }
    var next = room.settings;
    for (final entry in raw.entries) {
      final key = '${entry.key}';
      final value = entry.value;
      switch (key) {
        case 'discussionSeconds':
          if (value is! int ||
              value < LoupRoom.minDiscussionSeconds ||
              value > LoupRoom.maxDiscussionSeconds) {
            _violate(conn, 'مدة النقاش غالطة.', code: 'badField');
            return;
          }
          next = next.copyWith(discussionSeconds: value);
        case 'revealOnDeath':
        case 'firstNightNoKill':
        case 'hiddenComposition':
          if (value is! bool) {
            _violate(conn, 'إعداد غالط.', code: 'badField');
            return;
          }
          next = switch (key) {
            'revealOnDeath' => next.copyWith(revealOnDeath: value),
            'firstNightNoKill' => next.copyWith(firstNightNoKill: value),
            _ => next.copyWith(hiddenComposition: value),
          };
        default:
          _violate(conn, 'إعداد ما نعرفوهش.', code: 'badField');
          return;
      }
    }
    if (!room.setSettings(conn.playerId!, next, DateTime.now())) {
      _error(conn, 'صاحب الغرفة برك ينجّم يبدّل الإعدادات، وقبل ما تبدا اللعبة.');
      return;
    }
    _loupBroadcast(room);
  }

  void _loupAct(_Connection conn, Object? raw) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (raw is! Map || raw.length > 8) {
      _violate(conn, 'فعل غالط.', code: 'badField');
      return;
    }
    const allowed = {
      'step',
      'target',
      'second',
      'suspect',
      'a',
      'b',
      'heal',
      'kill',
      'take',
    };
    final action = <String, dynamic>{};
    for (final entry in raw.entries) {
      final key = '${entry.key}';
      final value = entry.value;
      if (!allowed.contains(key)) {
        _violate(conn, 'فعل غالط.', code: 'badField');
        return;
      }
      if (value != null &&
          value is! String &&
          value is! int &&
          value is! bool) {
        _violate(conn, 'فعل غالط.', code: 'badField');
        return;
      }
      if (value is String && value.length > 32) {
        _violate(conn, 'فعل غالط.', code: 'badField');
        return;
      }
      action[key] = value;
    }
    if (room.act(conn.playerId!, action, DateTime.now())) {
      _loupBroadcast(room);
    }
  }

  void _loupVote(_Connection conn, String? target) {
    final room = _loupRoomOf(conn);
    if (room == null || target == null) return;
    if (room.vote(conn.playerId!, target, DateTime.now())) {
      _loupBroadcast(room);
    }
  }

  void _loupHunter(_Connection conn, Object? raw) {
    final room = _loupRoomOf(conn);
    if (room == null) return;
    if (raw != null && (raw is! String || raw.length > 32)) {
      _violate(conn, 'هدف غالط.', code: 'badField');
      return;
    }
    if (room.hunterShoot(conn.playerId!, raw as String?, DateTime.now())) {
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

  /// خروج صريح من اللاعب: نعلنوه في الحين بلا ما نستنّاو تسكير الـsocket
  /// (على Render تسكير الـsocket ينجّم يتأخّر ~10 ثواني).
  void _loupLeave(_Connection conn) {
    final room = _loupRoomOf(conn);
    final id = conn.playerId;
    if (room == null || id == null) return;
    conn.loupCode = null;
    conn.playerId = null;
    if (room.markOffline(id, DateTime.now())) {
      _loupBroadcast(room);
    }
  }

  LoupRoom? _loupRoomOf(_Connection conn) {
    final code = conn.loupCode;
    if (code == null || conn.playerId == null) return null;
    return _loupRooms[code];
  }

  // --- دورة الحياة والحفظ ---

  void _tick() {
    if (_closed) return;
    try {
      final now = DateTime.now();
      for (final conn in _connections.values.toList()) {
        final silent = now.difference(conn.lastSeen);
        final idleNoRoom = !conn.inRoom &&
            now.difference(conn.connectedAt) > const Duration(minutes: 10);
        if (silent > const Duration(seconds: 90) || idleNoRoom) {
          _drop(conn);
          unawaited(conn.socket.close());
        }
      }
      for (final room in _rooms.values.toList()) {
        if (room.tick(now)) _broadcast(room);
        if (room.isEmpty) _evictRoom(room.code, loup: false);
      }
      for (final room in _loupRooms.values.toList()) {
        if (room.tick(now)) _loupBroadcast(room);
        if (room.isEmpty) _evictRoom(room.code, loup: true);
      }
      // نظّف خرائط الحدود من IPs قديمة باش ما تكبرش بلا حد.
      if (now.second == 0) {
        for (final map in [_connectAttempts, _creations, _joinFailures]) {
          map.removeWhere((_, list) {
            _prune(list, now, const Duration(hours: 1));
            return list.isEmpty;
          });
        }
      }
    } on Object catch (error) {
      _log('tick_error', {'error': '$error'});
    }
  }

  /// غرفة ماتت (مهجورة/خاملة): علّم المتصلين وحرّر الكود.
  void _evictRoom(String code, {required bool loup}) {
    if (loup) {
      _loupRooms.remove(code);
    } else {
      _rooms.remove(code);
    }
    _stateDirty = true;
    for (final conn in _connections.values.toList()) {
      if (loup ? conn.loupCode != code : conn.code != code) continue;
      _error(conn, 'الغرفة تسكّرت بعد خمول طويل. اعمل غرفة جديدة.',
          code: 'roomClosed');
      conn
        ..playerId = null
        ..code = null
        ..loupCode = null;
    }
    _log('room_evicted', {
      'game': loup ? 'loup' : 'impostor',
      'rooms': _rooms.length + _loupRooms.length,
    });
  }

  Future<void> _loadState() async {
    final store = _store;
    if (store == null) return;
    String? payload;
    try {
      payload = await store.read();
    } on Object catch (error) {
      _log('snapshot_load_failed', {'error': '$error'});
      return;
    }
    if (payload == null) return;
    if (payload.length > 8 * 1024 * 1024) {
      _log('snapshot_too_large', {'bytes': payload.length});
      await store.writeCorruptBackup(payload);
      return;
    }
    Object? decoded;
    try {
      decoded = jsonDecode(payload);
    } on FormatException {
      // Snapshot فاسد: احفظ نسخة للتحقيق، وابدأ فارغ بدل ما تطيح.
      _log('snapshot_corrupt', {'bytes': payload.length});
      await store.writeCorruptBackup(payload);
      return;
    }
    if (decoded is! Map) {
      _log('snapshot_corrupt', {'bytes': payload.length});
      await store.writeCorruptBackup(payload);
      return;
    }
    final now = DateTime.now();
    final version = (decoded['version'] as num?)?.toInt() ?? 1;
    final classicRaw = version >= 2 ? decoded['rooms'] : null;
    final loupRaw = version >= 2 ? decoded['loupRooms'] : decoded['rooms'];
    // كانت الغرفة كلها خارج الاتصال وقت الحفظ، نرجّعو التاريخ الأصلي
    // باش تتنظّف بالخمول عادة بدل ما تعيّش ساعة كاملة زايدة.
    DateTime? abandonedSince(List<dynamic> rows) {
      DateTime? oldest;
      for (final raw in rows) {
        if (raw is! Map) return null;
        final seats = raw['seats'];
        if (seats is! List || seats.isEmpty) return null;
        for (final seat in seats) {
          if (seat is! Map) return null;
          final offline = seat['offlineSince'];
          if (offline is! num) return null;
          final at = DateTime.fromMillisecondsSinceEpoch(offline.toInt());
          if (oldest == null || at.isBefore(oldest)) oldest = at;
        }
      }
      return oldest;
    }

    var dropped = 0;
    if (classicRaw is List) {
      for (final raw in classicRaw.take(limits.maxRooms)) {
        if (raw is! Map) {
          dropped++;
          continue;
        }
        try {
          final room = RoomEngine.fromJson(
            Map<String, dynamic>.from(raw),
            random: _random,
          );
          if (room == null ||
              _rooms.containsKey(room.code) ||
              _loupRooms.containsKey(room.code)) {
            dropped++;
            continue;
          }
          room.resume(now, abandonedSince: abandonedSince(classicRaw));
          _rooms[room.code] = room;
          _bumpNextPlayer(room.seats.map((s) => s.id));
        } on Object {
          dropped++;
        }
      }
    }
    if (loupRaw is List) {
      for (final raw in loupRaw.take(limits.maxRooms)) {
        if (raw is! Map) {
          dropped++;
          continue;
        }
        try {
          final room = LoupRoom.fromJson(
            Map<String, dynamic>.from(raw),
            random: _random,
          );
          if (_rooms.containsKey(room.code) ||
              _loupRooms.containsKey(room.code)) {
            dropped++;
            continue;
          }
          room.resume(now, abandonedSince: abandonedSince(loupRaw));
          _loupRooms[room.code] = room;
          _bumpNextPlayer(room.seats.map((s) => s.id));
        } on Object {
          dropped++;
        }
      }
    }
    _log('snapshot_loaded', {
      'impostorRooms': _rooms.length,
      'loupRooms': _loupRooms.length,
      'droppedRooms': dropped,
      'storage': store.kind,
    });
  }

  Future<void> _saveState() async {
    final store = _store;
    if (store == null || _saving) return;
    _saving = true;
    _stateDirty = false;
    var failed = false;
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
      failed = true;
      _stateDirty = true;
      _log('snapshot_save_failed', {'error': '$error'});
    } finally {
      _saving = false;
      if (_stateDirty && !_closed) {
        if (failed) {
          // فشل الحفظ ما يعاودش يدور في حلقة: كل ثانية كان Upstash
          // طايح نحرقو الـCPU واللوغ. نسنّو مهل متزايدة (2،4،8…30ث).
          _saveRetries++;
          final wait = Duration(
            seconds: min(30, 1 << min(_saveRetries, 4)),
          );
          if (!_closed) {
            _saveRetryTimer?.cancel();
            _saveRetryTimer = Timer(wait, () {
              if (!_closed && !_saving) unawaited(_saveState());
            });
          }
        } else {
          _saveRetries = 0;
          unawaited(_saveState());
        }
      }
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
    if (conn.closed) return;
    try {
      conn.socket.add(jsonEncode(message));
    } on Object {
      _drop(conn);
    }
  }

  void _error(_Connection conn, String message, {String? code}) {
    _send(conn, {
      't': 'error',
      'message': message,
      if (code != null) 'code': code,
    });
  }

  void _drop(_Connection conn) {
    if (conn.closed && !_connections.containsKey(conn.socket)) return;
    conn.closed = true;
    _connections.remove(conn.socket);
    final id = conn.playerId;
    final code = conn.code;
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

  /// إغلاق نظيف: احفظ آخر حالة قبل ما تسكّر (SIGTERM متاع Render).
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _ticker?.cancel();
    _snapshotTimer?.cancel();
    _saveRetryTimer?.cancel();
    // استنّى حفظ جاري يكمل، وبعد احفظ الحالة النهائية ديما.
    while (_saving) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await _saveState();
    for (final socket in _connections.keys.toList()) {
      await socket.close();
    }
    _connections.clear();
    _rooms.clear();
    _loupRooms.clear();
    await _store?.close();
    await _http.close(force: true);
    _log('stopped');
  }
}

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final host = Platform.environment['HOST'] ?? '127.0.0.1';
  final server = await OnlineServer.start(host: host, port: port);
  var shuttingDown = false;
  for (final signal in [ProcessSignal.sigint, ProcessSignal.sigterm]) {
    try {
      signal.watch().listen(
        (_) async {
          if (shuttingDown) return;
          shuttingDown = true;
          // مهلة قصوى: Render يقتل بعدها، فما نعلّقوش.
          unawaited(
            Future<void>.delayed(const Duration(seconds: 8))
                .then((_) => exit(1)),
          );
          await server.close();
          exit(0);
        },
        onError: (Object _) {},
      );
    } on Object {
      // ويندوز ما يدعمش sigterm.
    }
  }
}
