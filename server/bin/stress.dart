// تجربة ضغط بعملاء محاكاة: غرف برشا للعبتين، رجوع جماعي،
// ورسائل خبيثة، مع قياس زمن ورام. السيرفر يخدم في نفس العملية
// بحدود مرخية (الحدود الإنتاجية تحظر IP واحد يصنع مئات الغرف،
// وهذا مقصود) — الهدف قياس المحرّك والبثّ، موش تجاوز الحماية.
//
//   dart run bin/stress.dart [غرف-شكون=25] [غرف-ذيب=10]
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'server.dart';

class Client {
  Client(this.socket) {
    socket.listen((raw) {
      if (raw is! String) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        messages.add(decoded);
        for (final waiter in _waiters.toList()) {
          if (waiter.$1(decoded)) {
            _waiters.remove(waiter);
            waiter.$2.complete(decoded);
          }
        }
      }
    }, onError: (Object _) {}, onDone: () {});
  }

  final WebSocket socket;
  final List<Map<String, dynamic>> messages = [];
  final List<
      (
        bool Function(Map<String, dynamic>),
        Completer<Map<String, dynamic>>
      )> _waiters = [];

  static Future<Client> connect(int port) async =>
      Client(await WebSocket.connect('ws://127.0.0.1:$port'));

  void send(Map<String, dynamic> message) => socket.add(jsonEncode(message));

  Map<String, dynamic>? get welcome =>
      messages.where((m) => m['t'] == 'welcome').firstOrNull;

  Future<Map<String, dynamic>> until(
    bool Function(Map<String, dynamic>) test,
  ) {
    for (final m in messages) {
      if (test(m)) return Future.value(m);
    }
    final completer = Completer<Map<String, dynamic>>();
    _waiters.add((test, completer));
    return completer.future.timeout(const Duration(seconds: 30));
  }

  Future<void> close() async {
    try {
      await socket.close();
    } on Object {
      // ديجا مسكّر.
    }
  }
}

double percentile(List<int> values, double p) {
  if (values.isEmpty) return 0;
  final sorted = [...values]..sort();
  return sorted[(sorted.length * p).floor().clamp(0, sorted.length - 1)]
      .toDouble();
}

Future<void> main(List<String> args) async {
  final impostorRooms = args.isNotEmpty ? int.parse(args[0]) : 25;
  final loupRooms = args.length > 1 ? int.parse(args[1]) : 10;
  final server = await OnlineServer.start(
    host: '127.0.0.1',
    port: 0,
    useEnvStore: false,
    limits: const ServerLimits(
      maxRooms: 10000,
      maxConnections: 10000,
      maxConnectionsPerIp: 10000,
      connectionAttemptsPerMinute: 100000,
      roomCreationsPerHourPerIp: 100000,
      joinFailuresPerWindow: 100000,
    ),
  );
  final stopwatch = Stopwatch()..start();
  final latencies = <int>[];
  final all = <Client>[];
  final seats = <(String, String, bool)>[]; // code, token, loup

  Future<Client> timedConnect() async {
    final watch = Stopwatch()..start();
    final client = await Client.connect(server.port);
    latencies.add(watch.elapsedMilliseconds);
    all.add(client);
    return client;
  }

  // غرف «شكون ما يعرفش؟» كاملة للتصويت.
  for (var r = 0; r < impostorRooms; r++) {
    final room = <Client>[];
    for (var i = 0; i < 4; i++) {
      room.add(await timedConnect());
    }
    room.first.send({'t': 'create', 'name': 'ضغط$r-1', 'v': 6});
    final code = (await room.first.until((m) => m['t'] == 'welcome'))['code'];
    for (var i = 1; i < 4; i++) {
      room[i]
          .send({'t': 'join', 'code': code, 'name': 'ضغط$r-${i + 1}', 'v': 6});
    }
    await room.first.until(
      (m) => m['t'] == 'state' && (m['players'] as List).length == 4,
    );
    seats.add(('$code', '${room.first.welcome!['token']}', false));
    room.first.send({'t': 'start'});
    await room.first.until((m) => m['t'] == 'state' && m['phase'] == 'reveal');
    for (final c in room) {
      c.send({'t': 'ready'});
    }
  }

  // غرف ذيب لبداية الليل.
  for (var r = 0; r < loupRooms; r++) {
    final room = <Client>[];
    for (var i = 0; i < 6; i++) {
      room.add(await timedConnect());
    }
    room.first.send({'t': 'loupCreate', 'name': 'ذيب$r-1', 'v': 6});
    final code = (await room.first.until((m) => m['t'] == 'welcome'))['code'];
    for (var i = 1; i < 6; i++) {
      room[i].send(
          {'t': 'loupJoin', 'code': code, 'name': 'ذيب$r-${i + 1}', 'v': 6});
    }
    await room.first.until(
      (m) => m['t'] == 'state' && (m['players'] as List).length == 6,
    );
    seats.add(('$code', '${room.first.welcome!['token']}', true));
    room.first.send({'t': 'loupStart'});
    await room.first.until((m) => m['t'] == 'state' && m['phase'] == 'reveal');
    for (final c in room) {
      c.send({'t': 'loupReady'});
    }
    await room.first.until((m) => m['t'] == 'state' && m['phase'] == 'night');
  }

  final setupMs = stopwatch.elapsedMilliseconds;
  stdout.writeln(
    'غرف: ${server.roomCount} شكون + ${server.loupRoomCount} ذيب، '
    'اتصالات: ${server.connectionCount}، إعداد في ${setupMs}ms',
  );

  // عاصفة رجوع: سكّر الكل وعاود ارجع بالتوكنات في نفس الوقت.
  for (final c in all) {
    await c.close();
  }
  all.clear();
  await Future<void>.delayed(const Duration(milliseconds: 500));
  final stormWatch = Stopwatch()..start();
  var rejoined = 0;
  await Future.wait([
    for (final (code, token, loup) in seats)
      () async {
        final client = await timedConnect();
        client.send({
          't': loup ? 'loupRejoin' : 'rejoin',
          'code': code,
          'name': 'راجع',
          'token': token,
          'v': 6,
        });
        await client.until((m) => m['t'] == 'welcome');
        rejoined++;
      }(),
  ]);
  stdout.writeln(
    'رجوع جماعي: $rejoined/${seats.length} في '
    '${stormWatch.elapsedMilliseconds}ms',
  );

  // فيضان رسائل خبيثة من 20 اتصال.
  final attackers = <Client>[];
  for (var i = 0; i < 20; i++) {
    attackers.add(await timedConnect());
  }
  for (final a in attackers) {
    for (var i = 0; i < 30; i++) {
      a.socket.add('خبيث $i {{{');
      a.send({'t': 'join', 'code': '0000', 'name': 'مهاجم', 'v': 6});
    }
  }
  await Future<void>.delayed(const Duration(seconds: 2));

  // نبض بعد كل هذا: السيرفر لازم يجاوب بسرعة.
  final pingWatch = Stopwatch()..start();
  final probe = await timedConnect();
  probe.send({'t': 'ping'});
  await probe.until((m) => m['t'] == 'pong');
  final pingMs = pingWatch.elapsedMilliseconds;

  stdout.writeln(
    'اتصال: p50=${percentile(latencies, 0.5)}ms '
    'p95=${percentile(latencies, 0.95)}ms '
    'max=${latencies.reduce((a, b) => a > b ? a : b)}ms '
    '(${latencies.length} اتصال)',
  );
  stdout.writeln('نبض بعد الفيضان: ${pingMs}ms');
  stdout.writeln(
    'رام العملية (سيرفر+عملاء): '
    '${(ProcessInfo.currentRss / 1024 / 1024).toStringAsFixed(1)}MB، '
    'أقصى: ${(ProcessInfo.maxRss / 1024 / 1024).toStringAsFixed(1)}MB',
  );
  stdout.writeln(
    'غرف بعد كل شيء: ${server.roomCount + server.loupRoomCount}، '
    'اتصالات: ${server.connectionCount}',
  );
  for (final c in [...all, ...attackers, probe]) {
    await c.close();
  }
  await server.close();
  stdout.writeln('PASS');
}
