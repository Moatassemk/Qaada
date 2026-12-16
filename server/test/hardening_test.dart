// اختبارات تصليب السيرفر بعملاء محاكاة على WebSocket حقيقي:
// رسائل خبيثة، حدود ومعدّلات، سرقة بلاصة، تسريب أسرار، نسخ بروتوكول،
// وحفظ فاسد/متدهور. تتشغّل بـ `dart test` من داخل server/.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:qaada_core/qaada_core.dart';
import 'package:test/test.dart';

import '../bin/server.dart';
import '../lib/state_store.dart';

class RawClient {
  RawClient(this.socket, {bool preClosed = false})
      : closed = preClosed {
    if (preClosed) return;
    socket.listen(
      (raw) {
        if (raw is String) {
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
        }
      },
      onDone: () => closed = true,
      onError: (Object _) => closed = true,
    );
  }

  final WebSocket socket;
  final List<Map<String, dynamic>> messages = [];
  final List<
      (
        bool Function(Map<String, dynamic>),
        Completer<Map<String, dynamic>>
      )> _waiters = [];
  bool closed = false;

  static Future<RawClient> connect(
    int port, {
    Map<String, dynamic>? headers,
  }) async {
    try {
      final socket = await WebSocket.connect(
        'ws://127.0.0.1:$port',
        headers: headers ?? const <String, dynamic>{},
      );
      return RawClient(socket);
    } on Object {
      // الرفض قبل الـupgrade (403/429) يطلع استثناء من WebSocket.connect.
      // نرجّعو عميل مسكّر باش الاختبار يتحقّق من الرفض بلا ما يطيح.
      return RawClient.rejected();
    }
  }

  /// عميل ما نجحش يتصل (رفض قبل الـupgrade). `socket` باش ما يتستخدمش.
  RawClient.rejected()
      : socket = _RejectedSocket(),
        closed = true {
    // ما فماش ستريم يستمع.
  }

  void send(Object? value) {
    if (closed) return;
    socket.add(value is String ? value : jsonEncode(value));
  }

  List<Map<String, dynamic>> get errors => [
        for (final m in messages)
          if (m['t'] == 'error') m
      ];

  Map<String, dynamic>? get welcome =>
      messages.where((m) => m['t'] == 'welcome').firstOrNull;

  Map<String, dynamic>? get state =>
      messages.where((m) => m['t'] == 'state').lastOrNull;

  Future<Map<String, dynamic>> until(
    bool Function(Map<String, dynamic>) test, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    for (final m in messages) {
      if (test(m)) return Future.value(m);
    }
    final completer = Completer<Map<String, dynamic>>();
    _waiters.add((test, completer));
    return completer.future.timeout(timeout);
  }

  Future<Map<String, dynamic>> untilState(
    bool Function(Map<String, dynamic>) test,
  ) =>
      until((m) => m['t'] == 'state' && test(m));

  Future<void> close() async {
    try {
      await socket.close();
    } on Object {
      // ديجا مسكّر.
    }
  }
}

/// مكان سوكيت لعميل مترفض: يرمي كان أحد يحاول يستعملو.
class _RejectedSocket implements WebSocket {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('client was rejected before upgrade');
}

Future<OnlineServer> startServer({
  ServerLimits? limits,
  StateStore? store,
}) =>
    OnlineServer.start(
      host: '127.0.0.1',
      port: 0,
      useEnvStore: false,
      store: store,
      limits: limits ?? const ServerLimits(),
      random: Random(42),
    );

Future<List<RawClient>> impostorRoom(OnlineServer server, int players) async {
  final clients = <RawClient>[];
  for (var i = 0; i < players; i++) {
    clients.add(await RawClient.connect(server.port));
  }
  clients.first.send({'t': 'create', 'name': 'لاعب1', 'v': 8});
  final welcome = await clients.first.until((m) => m['t'] == 'welcome');
  final code = welcome['code'];
  for (var i = 1; i < players; i++) {
    clients[i]
        .send({'t': 'join', 'code': code, 'name': 'لاعب${i + 1}', 'v': 8});
  }
  for (final c in clients) {
    await c.untilState(
      (s) => (s['players'] as List<dynamic>).length == players,
    );
  }
  return clients;
}

void main() {
  group('رسائل خبيثة', () {
    test('JSON خايب/أنواع غالطة/مجهول/كبير/ثنائي ما يطيّحوش السيرفر', () async {
      final server = await startServer();
      addTearDown(server.close);
      final client = await RawClient.connect(server.port);
      client.send('مو JSON');
      client.send('[1,2,3]');
      client.send({'t': 42});
      client.send({'t': 'hackThePlanet'});
      client.send({
        't': 'join',
        'code': {'nested': true},
        'name': 'x'
      });
      client.send({'t': 'create', 'name': 'x' * 5000});
      client.send('x' * 20000);
      client.socket.add([1, 2, 3]);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(client.errors.length, greaterThanOrEqualTo(6));
      // السيرفر مازال حي ويخدم عميل نظيف.
      final good = await RawClient.connect(server.port);
      good.send({'t': 'create', 'name': 'نظيف', 'v': 8});
      final welcome = await good.until((m) => m['t'] == 'welcome');
      expect(welcome['version'], protocolVersion);
      await client.close();
      await good.close();
    });

    test('إطار أكبر من السقف يتسكّر قبل ما يتبفّر الكل', () async {
      final server = await startServer();
      addTearDown(server.close);
      final client = await RawClient.connect(server.port);
      // 4MB: فوق سقف الإطار (64KB) ببرشا. السيرفر لازم يسكّر الاتصال
      // بخطأ بروتوكول بدل ما يبفّر الرسالة الكل في الرام.
      client.send('x' * (4 * 1024 * 1024));
      // `RawClient` يسمع للستريم ديجا؛ نسنّو `closed` يتقلب.
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (!client.closed && DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(client.closed, isTrue, reason: 'الإطار الكبير لازم يسكّر الاتصال');
      // السيرفر مازال يخدم غيره عادي.
      final good = await RawClient.connect(server.port);
      good.send({'t': 'create', 'name': 'نظيف2', 'v': 8});
      final welcome = await good.until((m) => m['t'] == 'welcome');
      expect(welcome['code'], isNotNull);
      await good.close();
    });

    test('Origin من متصفّح مرفوض كان ما هوش في القائمة', () async {
      final server = await startServer();
      addTearDown(server.close);
      final rejected = await RawClient.connect(
        server.port,
        headers: {'Origin': 'https://evil.example'},
      );
      expect(rejected.closed, isTrue, reason: 'Origin غريب لازم يترفض');
      // التطبيق الأصلي (بلا Origin) يبقى مسموح.
      final native = await RawClient.connect(server.port);
      native.send({'t': 'create', 'name': 'تطبيق', 'v': 8});
      final welcome = await native.until((m) => m['t'] == 'welcome');
      expect(welcome['code'], isNotNull);
      await native.close();
    });

    test('Origin مسموح كي يكون في QAADA_ALLOWED_ORIGINS', () async {
      final server = await startServer(
        limits: const ServerLimits(allowedOrigins: {'https://qaada.tn'}),
      );
      addTearDown(server.close);
      final allowed = await RawClient.connect(
        server.port,
        headers: {'Origin': 'https://qaada.tn'},
      );
      allowed.send({'t': 'ping'});
      await allowed.until((m) => m['t'] == 'pong');
      await allowed.close();
    });

    test('X-Forwarded-For: نقراو آخر عنصر باش ما يتزوّرش الـIP', () async {
      final server = await startServer(
        limits: const ServerLimits(
          trustProxy: true,
          connectionAttemptsPerMinute: 2,
        ),
      );
      addTearDown(server.close);
      // عميل يزوّر أول عنصر باش يهرب من حدّ الاتصالات.
      final a = await RawClient.connect(
        server.port,
        headers: {'X-Forwarded-For': '10.0.0.1, 203.0.113.9'},
      );
      await a.close();
      await RawClient.connect(
        server.port,
        headers: {'X-Forwarded-For': '10.0.0.2, 203.0.113.9'},
      );
      // الثالث من نفس الـIP الحقيقي لازم يترفض رغم تبديل أول عنصر.
      final rejected = await RawClient.connect(
        server.port,
        headers: {'X-Forwarded-For': '10.0.0.3, 203.0.113.9'},
      );
      expect(rejected.closed, isTrue, reason: 'الـIP الحقيقي واحد');
    });

    test('فيضان رسائل يتحدّد وما يأثّرش على غرفة أخرى', () async {
      final server = await startServer(
        limits: const ServerLimits(messagesBurst: 10, messagesPerSecond: 2),
      );
      addTearDown(server.close);
      final flood = await RawClient.connect(server.port);
      for (var i = 0; i < 60; i++) {
        flood.send({'t': 'ping'});
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(
        flood.errors.any((e) => e['code'] == 'rateLimited'),
        isTrue,
      );
      final good = await RawClient.connect(server.port);
      good.send({'t': 'ping'});
      await good.until((m) => m['t'] == 'pong');
      await flood.close();
      await good.close();
    });
  });

  group('حدود وتخمّن أكواد', () {
    test('محاولات انضمام فاشلة برشا تحظر الـIP مؤقتًا', () async {
      final server = await startServer(
        limits: const ServerLimits(joinFailuresPerWindow: 3),
      );
      addTearDown(server.close);
      final host = await RawClient.connect(server.port);
      host.send({'t': 'create', 'name': 'صاحب', 'v': 8});
      final code = (await host.until((m) => m['t'] == 'welcome'))['code'];
      final attacker = await RawClient.connect(server.port);
      for (var i = 0; i < 3; i++) {
        attacker.send({'t': 'join', 'code': '0000', 'name': 'مهاجم', 'v': 8});
        await Future<void>.delayed(const Duration(milliseconds: 80));
      }
      // حتى الكود الصحيح يترفض وقت الحظر.
      attacker.send({'t': 'join', 'code': code, 'name': 'مهاجم', 'v': 8});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(attacker.welcome, isNull);
      expect(
        attacker.errors.any((e) => e['code'] == 'rateLimited'),
        isTrue,
      );
      await host.close();
      await attacker.close();
    });

    test('سقف الغرف يترفض برسالة واضحة', () async {
      final server = await startServer(
        limits: const ServerLimits(maxRooms: 1),
      );
      addTearDown(server.close);
      final a = await RawClient.connect(server.port);
      a.send({'t': 'create', 'name': 'أول', 'v': 8});
      await a.until((m) => m['t'] == 'welcome');
      final b = await RawClient.connect(server.port);
      b.send({'t': 'loupCreate', 'name': 'ثاني', 'v': 8});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(b.welcome, isNull);
      expect(b.errors.any((e) => e['code'] == 'serverFull'), isTrue);
      await a.close();
      await b.close();
    });

    test('اتصال واحد = غرفة وحدة (ما فماش خلط بين اللعبتين)', () async {
      final server = await startServer();
      addTearDown(server.close);
      final client = await RawClient.connect(server.port);
      client.send({'t': 'create', 'name': 'مخلّط', 'v': 8});
      await client.until((m) => m['t'] == 'welcome');
      client.send({'t': 'loupCreate', 'name': 'مخلّط', 'v': 8});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(
        client.messages.where((m) => m['t'] == 'welcome').length,
        1,
      );
      expect(client.errors.any((e) => e['code'] == 'alreadyInRoom'), isTrue);
      await client.close();
    });
  });

  group('هوية وبلاصات', () {
    test('الرجوع بالاسم برك مرفوض، بالتوكن يخدم، والقديم يتسكّر', () async {
      final server = await startServer();
      addTearDown(server.close);
      final clients = await impostorRoom(server, 3);
      final code = clients.first.welcome!['code'];
      final victimToken = clients[1].welcome!['token'];
      final victimId = clients[1].welcome!['you'];
      await clients[1].close();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      final thief = await RawClient.connect(server.port);
      thief.send({'t': 'rejoin', 'code': code, 'name': 'لاعب2', 'v': 8});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(thief.welcome, isNull, reason: 'الاسم ما يسرقش البلاصة');
      await thief.close();

      final back = await RawClient.connect(server.port);
      back.send({
        't': 'rejoin',
        'code': code,
        'name': 'لاعب2',
        'token': victimToken,
        'v': 8,
      });
      final welcome = await back.until((m) => m['t'] == 'welcome');
      expect(welcome['you'], victimId);
      for (final c in clients) {
        await c.close();
      }
      await back.close();
    });

    test('اسم مكرّر في نفس الغرفة مرفوض', () async {
      final server = await startServer();
      addTearDown(server.close);
      final host = await RawClient.connect(server.port);
      host.send({'t': 'create', 'name': 'نفس الاسم', 'v': 8});
      final code = (await host.until((m) => m['t'] == 'welcome'))['code'];
      final dup = await RawClient.connect(server.port);
      dup.send({'t': 'join', 'code': code, 'name': 'نفس الاسم', 'v': 8});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(dup.welcome, isNull);
      expect(dup.errors.any((e) => e['code'] == 'nameTaken'), isTrue);
      await host.close();
      await dup.close();
    });

    test('كود الغرفة 6 أرقام، و4 أرقام القديمة مازالت تنضم', () async {
      final server = await startServer();
      addTearDown(server.close);
      final creator = await RawClient.connect(server.port);
      creator.send({'t': 'create', 'name': 'صاحب6', 'v': 8});
      final welcome = await creator.until((m) => m['t'] == 'welcome');
      final code = '${welcome['code']}';
      expect(RegExp(r'^\d{6}$').hasMatch(code), isTrue,
          reason: 'الأكواد الجديدة 6 أرقام: $code');

      // غرفة قديمة (4 أرقام) زرعناها: الانضمام ليها لازم يخدم.
      final legacyCode = server.seedLegacyRoom('4821');
      final legacy = await RawClient.connect(server.port);
      legacy.send({'t': 'join', 'code': legacyCode, 'name': 'زائر', 'v': 8});
      final legacyState =
          await legacy.untilState((s) => s['code'] == legacyCode);
      expect(legacyState['code'], '4821');
      await creator.close();
      await legacy.close();
    });

    test('نسخة بروتوكول خارج المجال: خطأ واضح وتسكير', () async {
      final server = await startServer();
      addTearDown(server.close);
      final client = await RawClient.connect(server.port);
      client.send({'t': 'create', 'name': 'قديم', 'v': 99});
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(client.welcome, isNull);
      expect(
        client.errors.any((e) => e['code'] == 'versionMismatch'),
        isTrue,
      );
      expect(client.closed, isTrue);
    });
  });

  group('أسرار ما تتسرّبش', () {
    test('الكلمة ما توصلش للغريب وعدد الأصوات الحي مخفي', () async {
      final server = await startServer();
      addTearDown(server.close);
      final clients = await impostorRoom(server, 4);
      clients.first.send({'t': 'start'});
      for (final c in clients) {
        await c.untilState((s) => s['phase'] == 'reveal');
      }
      final impostor = clients.firstWhere(
        (c) => (c.state!['you'] as Map)['role'] == 'impostor',
      );
      final word = clients
          .map((c) => (c.state!['you'] as Map)['word'])
          .firstWhere((w) => w != null);
      expect((impostor.state!['you'] as Map)['word'], isNull);
      // حتى رسالة وحدة وصلت للغريب ما فيها الكلمة.
      expect(jsonEncode(impostor.messages).contains('$word'), isFalse);
      for (final c in clients) {
        c.send({'t': 'ready'});
      }
      for (final c in clients) {
        await c.untilState((s) => s['phase'] == 'discuss');
      }
      clients.first.send({'t': 'skip'});
      for (final c in clients) {
        await c.untilState((s) => s['phase'] == 'vote');
      }
      final target = (clients.first.state!['players'] as List<dynamic>)
          .map((p) => (p as Map)['id'])
          .firstWhere((id) => id != clients.first.welcome!['you']);
      clients.first.send({'t': 'vote', 'target': target});
      await Future<void>.delayed(const Duration(milliseconds: 300));
      for (final c in clients) {
        for (final p in c.state!['players'] as List<dynamic>) {
          expect((p as Map)['votes'], 0, reason: 'أصوات حية مخفية');
        }
      }
      for (final c in clients) {
        await c.close();
      }
    });

    test('ذيب: لا actors لا أدوار حية لا أعلام ذياب لغير الذياب', () async {
      final server = await startServer();
      addTearDown(server.close);
      final clients = <RawClient>[];
      for (var i = 0; i < 6; i++) {
        clients.add(await RawClient.connect(server.port));
      }
      clients.first.send({'t': 'loupCreate', 'name': 'ذيب1', 'v': 8});
      final code =
          (await clients.first.until((m) => m['t'] == 'welcome'))['code'];
      for (var i = 1; i < 6; i++) {
        clients[i].send(
            {'t': 'loupJoin', 'code': code, 'name': 'ذيب${i + 1}', 'v': 8});
      }
      for (final c in clients) {
        await c.untilState(
          (s) => (s['players'] as List<dynamic>).length == 6,
        );
      }
      clients.first.send({'t': 'loupStart'});
      for (final c in clients) {
        await c.untilState((s) => s['phase'] == 'reveal');
      }
      for (final c in clients) {
        c.send({'t': 'loupReady'});
      }
      for (final c in clients) {
        await c.untilState((s) => s['phase'] == 'night');
      }
      for (final c in clients) {
        final state = c.state!;
        final me = state['you'] as Map;
        final step = state['step'] as Map?;
        expect(step?['actors'], isNull, reason: 'actors تفضح الأدوار');
        expect(state.containsKey('bigWolfActive'), isFalse);
        expect(state.containsKey('curiousActive'), isFalse);
        for (final p in state['players'] as List<dynamic>) {
          expect((p as Map)['role'], isNull, reason: 'دور حي مكشوف');
        }
        if (me['team'] != 'wolves') {
          expect(me['wolves'], isEmpty);
          expect(me['wolfIds'], isEmpty);
          expect(me.containsKey('bigWolfActive'), isFalse);
        }
        if (me['role'] != 'witch') {
          expect(me['witchVictims'], isEmpty);
          expect(me.containsKey('healLeft'), isFalse);
        }
        if (me['role'] != 'seer') {
          expect(me['seerSeen'], isEmpty);
        }
      }
      for (final c in clients) {
        await c.close();
      }
    });
  });

  group('محرك: سلطة السيرفر', () {
    test('إعادة تصويت الذيب على المتعادلين برك', () {
      final room = LoupRoom(
        code: '1234',
        hostId: 'p1',
        hostName: 'أ',
        random: Random(3),
      );
      for (var i = 2; i <= 6; i++) {
        room.join('p$i', 'لاعب$i');
      }
      final now = DateTime(2026, 1, 1, 20);
      expect(room.start('p1', now), isTrue);
      // قفز مباشر لمرحلة تصويت إعادة (حالة داخلية للاختبار).
      room.phase = LoupPhase.vote;
      room.revote = true;
      room.tieIds = [1, 2];
      final outsider = room.seats[3].id;
      final voter = room.aliveSeats.firstWhere(
        (s) => s.id != outsider && s.id != room.seats[1].id,
      );
      expect(room.vote(voter.id, outsider, now), isFalse);
      expect(room.vote(voter.id, room.seats[1].id, now), isTrue);
      // صوت ثاني من نفس اللاعب مرفوض.
      expect(room.vote(voter.id, room.seats[2].id, now), isFalse);
    });

    test('غرفة خاملة/مهجورة تتنظّف والبلاصة وسط اللعبة تبقى', () {
      final room = RoomEngine(
        code: '1234',
        hostId: 'p1',
        hostName: 'أ',
        random: Random(3),
      );
      room.join('p2', 'ب');
      room.join('p3', 'ج');
      final now = DateTime(2026, 1, 1, 20);
      expect(room.start('p1', ['كلمة'], now), isTrue);
      room.markOffline('p2', now);
      // بعد ساعة: البلاصة وسط اللعبة ما تتحذفش.
      room.tick(now.add(const Duration(minutes: 61)));
      expect(room.seats.length, 3);
      // الكل خارج الاتصال أكثر من ساعة: الغرفة تموت.
      room.markOffline('p1', now);
      room.markOffline('p3', now);
      room.tick(now.add(const Duration(hours: 2)));
      expect(room.isEmpty, isTrue);
    });

    test('صاحب غرفة خارج الاتصال: الراجع ياخذ القيادة', () {
      final room = RoomEngine(
        code: '1234',
        hostId: 'p1',
        hostName: 'أ',
        random: Random(3),
      );
      room.join('p2', 'ب');
      room.join('p3', 'ج');
      final now = DateTime(2026, 1, 1, 20);
      room.markOffline('p1', now);
      room.markOffline('p2', now);
      room.markOffline('p3', now);
      // القيادة تتبع المتصلين: آخر واحد خرج هو صاحبها الاسمي.
      expect(room.hostId, 'p3');
      expect(room.rejoin(room.seat('p2')!.token, 'ب'), 'p2');
      expect(room.hostId, 'p2');
    });
  });

  group('حفظ', () {
    test('إعداد Upstash ناقص يعلن تحذير وما يطيحش بصمت', () {
      final store = stateStoreFromEnv(environment: {
        'QAADA_STATE_URL': 'https://abc.upstash.io',
        'QAADA_STATE_FILE': 'x.json',
      });
      expect(store?.kind, 'file');
      expect(store?.configuredKind, 'upstash-incomplete');
      expect(store?.warning, isNotNull);
      final insecure = stateStoreFromEnv(environment: {
        'QAADA_STATE_URL': 'http://evil.example.com',
        'QAADA_STATE_TOKEN': 'tok',
        'QAADA_STATE_FILE': 'x.json',
      });
      expect(insecure?.kind, 'file');
      expect(insecure?.warning, isNotNull);
    });

    test('Upstash طايح: الكتابة تطيح للملف والحالة متدهورة', () async {
      final dir = await Directory.systemTemp.createTemp('qaada_fb_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/state.json');
      final store = FallbackStateStore(
        UpstashStateStore(url: 'http://127.0.0.1:1', token: 'tok'),
        FileStateStore(file),
      );
      await store.write('{"version":2}');
      expect(store.degraded, isTrue);
      expect(store.kind, contains('degraded'));
      expect(await file.readAsString(), '{"version":2}');
      await store.close();
    });

    test('snapshot فاسد: السيرفر يقلع فارغ ويحفظ نسخة فاسدة', () async {
      final dir = await Directory.systemTemp.createTemp('qaada_corrupt_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/state.json');
      await file.writeAsString('هذا موش JSON {{{');
      final server = await startServer(store: FileStateStore(file));
      addTearDown(server.close);
      expect(server.roomCount, 0);
      final corrupt =
          dir.listSync().where((e) => e.path.contains('.corrupt-')).toList();
      expect(corrupt, isNotEmpty);
      final client = await RawClient.connect(server.port);
      client.send({'t': 'create', 'name': 'بعد الفساد', 'v': 8});
      await client.until((m) => m['t'] == 'welcome');
      await client.close();
    });

    test('استرجاع وسط اللعبة للعبتين بعد restart', () async {
      final dir = await Directory.systemTemp.createTemp('qaada_restore_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/state.json');
      final first = await startServer(store: FileStateStore(file));
      final clients = await impostorRoom(first, 3);
      final code = clients.first.welcome!['code'];
      final token = clients.first.welcome!['token'];
      clients.first.send({'t': 'start'});
      await clients.first.untilState((s) => s['phase'] == 'reveal');
      for (final c in clients) {
        await c.close();
      }
      await first.close(); // يحفظ عند الإغلاق النظيف.

      final second = await startServer(store: FileStateStore(file));
      addTearDown(second.close);
      expect(second.roomCount, 1);
      final back = await RawClient.connect(second.port);
      back.send({
        't': 'rejoin',
        'code': code,
        'name': 'لاعب1',
        'token': token,
        'v': 8,
      });
      final state = await back.untilState((s) => s['phase'] == 'reveal');
      expect((state['players'] as List<dynamic>).length, 3);
      await back.close();
    });

    test('بعد restart: البلاصات تولّي خارج الاتصال والقيادة تتبدّل', () async {
      final dir = await Directory.systemTemp.createTemp('qaada_host_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/state.json');
      final first = await startServer(store: FileStateStore(file));
      final clients = await impostorRoom(first, 3);
      final code = clients.first.welcome!['code'];
      final ids = [for (final c in clients) c.welcome!['you']];
      for (final c in clients) {
        await c.close();
      }
      await first.close(); // الصورة تتحفظ قبل تسكير السوكيتات.

      final second = await startServer(store: FileStateStore(file));
      addTearDown(second.close);
      final back = await RawClient.connect(second.port);
      addTearDown(back.close);
      // اسم جديد: البلاصات القديمة مازالت محفوظة، فالاسم المكرّر مرفوض.
      back.send({'t': 'join', 'code': code, 'name': 'لاعب4', 'v': 8});
      final joined = await back.until((m) {
        if (m['t'] != 'state' || m['code'] != code) return false;
        final players = m['players'];
        if (players is! List || players.length != ids.length + 1) return false;
        return players.any(
          (p) => p is Map && p['online'] == true,
        );
      });
      final players = (joined['players'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final online = [
        for (final p in players)
          if (p['online'] == true) p['id'],
      ];
      // البلاصات المحفوظة كلها خارج الاتصال، والوحيد الحيّ هو الراجع.
      expect(online.length, 1);
      expect(players.map((p) => p['id']).take(ids.length), ids);
      expect(
        joined['host'],
        online.single,
        reason: 'القيادة لازم تولّي لبلاصة حيّة، موش للغائب',
      );
    });
  });
}
