import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'room_client.dart' show qaadaProtocolVersion, serverUrl;

/// عميل WebSocket لغرفة «ذيب في الحومة» أونلاين.
class LoupClient {
  LoupClient._(this._socket) {
    _subscription = _socket.listen(
      _onData,
      onDone: _onDone,
      onError: (Object error) {
        _errors.add('الاتصال تسكّر: $error');
        _drop();
      },
      cancelOnError: true,
    );
    _ping = Timer.periodic(const Duration(seconds: 25), (_) {
      if (!_closedFlag) _send({'t': 'ping'});
    });
  }

  static Future<LoupClient> connect(
    String address, {
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final socket = await WebSocket.connect(serverUrl(address)).timeout(timeout);
    return LoupClient._(socket);
  }

  final WebSocket _socket;
  late final StreamSubscription<dynamic> _subscription;
  final _states = StreamController<Map<String, dynamic>>.broadcast();
  final _errors = StreamController<String>.broadcast();
  final _closed = StreamController<void>.broadcast();
  Timer? _ping;
  bool _closedFlag = false;
  bool _wasClosed = false;

  /// سرّ اللاعب، يجي مع welcome.
  String? token;

  Stream<Map<String, dynamic>> get states => _states.stream;
  Stream<String> get errors => _errors.stream;
  Stream<void> get closed => _closed.stream;
  bool get isClosed => _closedFlag;

  void create(String name) => _send({'t': 'loupCreate', 'name': name, 'v': qaadaProtocolVersion});

  void join(String code, String name) =>
      _send({'t': 'loupJoin', 'code': code, 'name': name, 'v': qaadaProtocolVersion});

  void rejoin(String code, String name, String token) => _send({
        't': 'loupRejoin',
        'code': code,
        'name': name,
        'token': token,
        'v': qaadaProtocolVersion,
      });

  void start() => _send({'t': 'loupStart'});

  /// إعدادات الغرفة (صاحب الغرفة برك، في اللوبي). تمرّر القيم اللي
  /// تحبّ تبدّلها برك.
  void setLoupSettings({
    int? discussionSeconds,
    bool? revealOnDeath,
    bool? firstNightNoKill,
    bool? hiddenComposition,
  }) =>
      _send({
        't': 'loupSettings',
        'settings': {
          if (discussionSeconds != null) 'discussionSeconds': discussionSeconds,
          if (revealOnDeath != null) 'revealOnDeath': revealOnDeath,
          if (firstNightNoKill != null) 'firstNightNoKill': firstNightNoKill,
          if (hiddenComposition != null) 'hiddenComposition': hiddenComposition,
        },
      });

  void ready() => _send({'t': 'loupReady'});

  void act(Map<String, dynamic> action) =>
      _send({'t': 'loupAct', 'action': action});

  void vote(String targetId) => _send({'t': 'loupVote', 'target': targetId});

  void hunterShoot(String? targetId) =>
      _send({'t': 'loupHunter', 'target': targetId});

  void skip() => _send({'t': 'loupSkip'});

  void again() => _send({'t': 'loupAgain'});

  /// يخبّر السيرفر بالخروج (قبل `close`) باش صلاحية الهوست تنتقل في الحين.
  void leave() => _send({'t': 'loupLeave'});

  void _onData(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      switch (decoded['t']) {
        case 'welcome':
          final value = decoded['token'];
          if (value is String) token = value;
          final serverVersion = decoded['version'];
          if (serverVersion is num &&
              serverVersion.toInt() < qaadaProtocolVersion) {
            _errors.add(
              'السيرفر أقدم من التطبيق (بروتوكول '
              '${serverVersion.toInt()} مقابل $qaadaProtocolVersion): '
              'يمكن بعض الحماية ما تخدمش حتى يتنشر الجديد.',
            );
          }
        case 'state':
          _states.add(decoded);
        case 'error':
          _errors.add('${decoded['message'] ?? 'غلط ما نعرفوهوش'}');
      }
    } on FormatException {
      _errors.add('جواب ما تفهمش من السيرفر');
    }
  }

  void _onDone() {
    _errors.add('الاتصال تسكّر مع السيرفر');
    _drop();
  }

  void _drop() {
    if (_closedFlag) return;
    _closedFlag = true;
    _ping?.cancel();
    if (!_wasClosed) {
      _wasClosed = true;
      _closed.add(null);
    }
  }

  void _send(Map<String, dynamic> message) {
    if (_closedFlag) return;
    try {
      _socket.add(jsonEncode(message));
    } on StateError {
      _drop();
    }
  }

  Future<void> close() async {
    _closedFlag = true;
    _ping?.cancel();
    await _socket.close();
    await _subscription.cancel();
    await _states.close();
    await _errors.close();
    await _closed.close();
  }
}
