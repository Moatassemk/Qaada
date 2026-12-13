import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// عميل WebSocket للغرف. بلا Flutter باش ينجّم يتجرّب بسكريبت.
class RoomClient {
  RoomClient._(this._socket) {
    _subscription = _socket.listen(
      _onData,
      onDone: _onDone,
      onError: (Object error) {
        _errors.add('الاتصال تسكّر: $error');
        _closed = true;
      },
      cancelOnError: true,
    );
  }

  static Future<RoomClient> connect(
    String address, {
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final socket = await WebSocket.connect(serverUrl(address)).timeout(timeout);
    return RoomClient._(socket);
  }

  final WebSocket _socket;
  late final StreamSubscription<dynamic> _subscription;
  final _states = StreamController<Map<String, dynamic>>.broadcast();
  final _errors = StreamController<String>.broadcast();
  bool _closed = false;

  Stream<Map<String, dynamic>> get states => _states.stream;
  Stream<String> get errors => _errors.stream;
  bool get isClosed => _closed;

  void create(String name) => _send({'t': 'create', 'name': name});

  void join(String code, String name) =>
      _send({'t': 'join', 'code': code, 'name': name});

  void start() => _send({'t': 'start'});

  void ready() => _send({'t': 'ready'});

  void skip() => _send({'t': 'skip'});

  void vote(String playerId) => _send({'t': 'vote', 'target': playerId});

  void _onData(dynamic raw) {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      switch (decoded['t']) {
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
    if (_closed) return;
    _closed = true;
    _errors.add('الاتصال تسكّر مع السيرفر');
  }

  void _send(Map<String, dynamic> message) {
    if (_closed) return;
    _socket.add(jsonEncode(message));
  }

  Future<void> close() async {
    _closed = true;
    await _subscription.cancel();
    await _socket.close();
    await _states.close();
    await _errors.close();
  }
}

/// يقبل «1.2.3.4:8080» ولا «http://…» ويصلّحهم لـ ws.
String serverUrl(String raw) {
  var value = raw.trim();
  if (value.isEmpty) {
    throw const FormatException('عنوان السيرفر فارغ');
  }
  if (!value.contains('://')) value = 'ws://$value';
  final uri = Uri.parse(value);
  final scheme = switch (uri.scheme) {
    'ws' || 'wss' => uri.scheme,
    'http' => 'ws',
    'https' => 'wss',
    _ => throw FormatException('عنوان ما يتعرفش: $raw'),
  };
  if (uri.host.isEmpty) {
    throw const FormatException('عنوان السيرفر ناقص');
  }
  return uri.replace(scheme: scheme).toString();
}
