import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'impostor_rules.dart';

/// نسخة البروتوكول اللي يفهمها العميل. السيرفر يرفض نسخ خارج
/// المجال المدعوم برسالة واضحة بدل ما يكسّر اللعبة بصمت.
const int qaadaProtocolVersion = 8;

/// عميل WebSocket للغرف. بلا Flutter باش ينجّم يتجرّب بسكريبت.
class RoomClient {
  RoomClient._(this._socket) {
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
  final _closed = StreamController<void>.broadcast();
  Timer? _ping;
  bool _closedFlag = false;
  bool _wasClosed = false;

  /// سرّ اللاعب، يجي مع welcome.
  String? token;

  Stream<Map<String, dynamic>> get states => _states.stream;
  Stream<String> get errors => _errors.stream;

  /// تصدير كي الاتصال يتقطع بلا ما نسكّروه.
  Stream<void> get closed => _closed.stream;
  bool get isClosed => _closedFlag;

  void create(String name) => _send({'t': 'create', 'name': name, 'v': qaadaProtocolVersion});

  void join(String code, String name) =>
      _send({'t': 'join', 'code': code, 'name': name, 'v': qaadaProtocolVersion});

  /// يرجع للغرفة بنفس التوكن (ولا بنفس الاسم كان التوكن ضاع).
  void rejoin(String code, String name, String token) => _send({
        't': 'rejoin',
        'code': code,
        'name': name,
        'token': token,
        'v': qaadaProtocolVersion,
      });

  void setVoteTiming(VoteTiming timing) =>
      _send({'t': 'voteTiming', 'timing': timing.wireName});

  void start() => _send({'t': 'start'});

  void ready() => _send({'t': 'ready'});

  void skip() => _send({'t': 'skip'});

  void vote(String playerId) => _send({'t': 'vote', 'target': playerId});

  void guess(String value) => _send({'t': 'guess', 'value': value});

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
    // نسكّرو قبل ما نلغيو الاشتراك، باش تبدا رسالة الإغلاق للسيرفر.
    await _socket.close();
    await _subscription.cancel();
    await _states.close();
    await _errors.close();
    await _closed.close();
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
