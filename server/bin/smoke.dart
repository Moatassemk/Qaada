// تجربة كاملة على السيرفر الحقيقي بعملاء محاكاة (RoomClient نفسه
// متاع التطبيق): إنشاء/انضمام، توقيتات التصويت الثلاثة، تعادل،
// إقصاء غالط، الفرصة الأخيرة (تخمين صحيح وغالط)، والرجوع للغرفة.
//
//   dart run bin/smoke.dart            # سيرفر محلي مؤقّت
//   dart run bin/smoke.dart wss://…    # سيرفر منشور
//
// يخرج بـ exit code غير صفري كان أي تحقّق فشل.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:qaada_core/qaada_core.dart';

import 'server.dart';

class _Waiter {
  _Waiter(this.test, this.completer);

  final bool Function(Map<String, dynamic>) test;
  final Completer<Map<String, dynamic>> completer;
}

class Feed {
  Feed(RoomClient client) {
    client.states.listen((state) {
      latest = state;
      final ready = _waiters.where((w) => w.test(state)).toList();
      for (final w in ready) {
        _waiters.remove(w);
        w.completer.complete(state);
      }
    });
    client.errors.listen(errors.add);
  }

  Map<String, dynamic>? latest;
  final List<String> errors = [];
  final List<_Waiter> _waiters = [];

  Future<Map<String, dynamic>> until(
    bool Function(Map<String, dynamic>) test,
    String label, {
    Duration timeout = const Duration(seconds: 8),
  }) {
    final current = latest;
    if (current != null && test(current)) return Future.value(current);
    final waiter = _Waiter(test, Completer<Map<String, dynamic>>());
    _waiters.add(waiter);
    return waiter.completer.future.timeout(
      timeout,
      onTimeout: () => throw StateError('وقت فات: $label'),
    );
  }
}

class Player {
  Player(this.name, this.client) : feed = Feed(client);

  final String name;
  RoomClient client;
  Feed feed;

  Map<String, dynamic> get state => feed.latest!;
  Map<String, dynamic> get you => state['you'] as Map<String, dynamic>;
  String get id => '${you['id']}';
  String get token => '${you['token']}';
  bool get isImpostor => you['role'] == 'impostor';
  String? get word => you['word'] as String?;

  Future<void> phase(String phase, {Duration? timeout}) => feed.until(
        (s) => s['phase'] == phase,
        '$name يستنّى $phase',
        timeout: timeout ?? const Duration(seconds: 8),
      );

  Future<void> close() async {
    try {
      await client.close();
    } on Object {
      // ديجا مسكّر.
    }
  }
}

void check(bool condition, String label) {
  if (!condition) throw StateError('فشل: $label');
  stdout.writeln('  ✓ $label');
}

Future<RoomClient> connectRetry(String url) async {
  Object? last;
  for (var i = 0; i < 3; i++) {
    try {
      return await RoomClient.connect(
        url,
        timeout: const Duration(seconds: 60),
      );
    } on Object catch (error) {
      last = error;
      await Future<void>.delayed(const Duration(seconds: 3));
    }
  }
  throw StateError('ما قدرناش نتصلو بالسيرفر: $last');
}

int _playerCount(Map<String, dynamic> state) =>
    (state['players'] as List<dynamic>).length;

/// يعمل غرفة بـ4 لاعبين ويرجّعهم، الأول هو صاحب الغرفة.
Future<List<Player>> makeRoom(String url, List<String> names) async {
  final players = <Player>[];
  for (final name in names) {
    players.add(Player(name, await connectRetry(url)));
  }
  players.first.client.create(names.first);
  final created = await players.first.feed
      .until((s) => _playerCount(s) == 1, 'إنشاء الغرفة');
  final code = '${created['code']}';
  for (final player in players.skip(1)) {
    player.client.join(code, player.name);
  }
  for (final player in players) {
    await player.feed.until((s) => _playerCount(s) == names.length, 'انضمام');
  }
  return players;
}

Future<void> closeAll(List<Player> players) async {
  for (final player in players) {
    await player.close();
  }
}

/// يبدا اللعبة ويوصّل الكل لمرحلة النقاش، ويرجّع (الغريب، الكلمة).
Future<(Player, String)> startToDiscuss(List<Player> players) async {
  players.first.client.start();
  for (final player in players) {
    await player.phase('reveal');
  }
  final impostor = players.firstWhere((p) => p.isImpostor);
  final word = players.firstWhere((p) => p.word != null).word!;
  check(impostor.word == null, 'الكلمة ما وصلتش للي ما يعرفش');
  for (final player in players) {
    player.client.ready();
  }
  for (final player in players) {
    await player.phase('discuss');
  }
  return (impostor, word);
}

Future<void> scenarioTieAndCorrectGuess(String url) async {
  stdout.writeln('سيناريو 1: تصويت بعد كل جولة، تعادل، تخمين صحيح');
  final players = await makeRoom(url, ['الأول', 'الثاني', 'الثالث', 'الرابع']);
  try {
    final host = players.first;
    check(host.state['voteTiming'] == 'afterEachRound',
        'التوقيت الافتراضي: بعد كل جولة');

    // اللي ما هوش صاحب الغرفة ما يبدّلش التوقيت.
    players[1].client.setVoteTiming(VoteTiming.none);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    check(host.state['voteTiming'] == 'afterEachRound',
        'غير صاحب الغرفة ما ينجّمش يبدّل التوقيت');
    check(players[1].feed.errors.isNotEmpty, 'السيرفر رجّع خطأ للطلب المرفوض');

    host.client.start();
    for (final player in players) {
      await player.phase('reveal');
    }
    final impostor = players.firstWhere((p) => p.isImpostor);
    final word = players.firstWhere((p) => p.word != null).word!;
    check(impostor.word == null, 'الكلمة ما وصلتش للي ما يعرفش');

    // الثاني يقطع ويرجع بالتوكن لنفس البلاصة.
    final second = players[1];
    final code = '${host.state['code']}';
    final token = second.token;
    final secondId = second.id;
    await second.close();
    await host.feed.until(
      (s) => (s['players'] as List<dynamic>).any(
        (p) =>
            (p as Map<String, dynamic>)['id'] == secondId &&
            p['online'] == false,
      ),
      'الثاني offline',
    );
    second.client = await connectRetry(url);
    second.feed = Feed(second.client);
    second.client.rejoin(code, second.name, token);
    await second.phase('reveal');
    check(second.id == secondId, 'الرجوع بالتوكن لنفس البلاصة');

    for (final player in players) {
      player.client.ready();
    }
    for (final player in players) {
      await player.phase('discuss');
    }
    host.client.skip();
    for (final player in players) {
      await player.phase('vote');
    }

    // تعادل: كل واحد يصوّت للي بعدو.
    for (var i = 0; i < players.length; i++) {
      players[i].client.vote(players[(i + 1) % players.length].id);
    }
    await host.phase('tally');
    check(host.state['lastOutcome'] == 'tie', 'التعادل تعرّف عليه');
    check((host.state['lastTally'] as List<dynamic>).length == 4,
        'فرز التعادل فيه 4 أصوات');

    // بعد فرز التعادل ترجع جولة نقاش جديدة.
    await host.feed.until(
      (s) => s['phase'] == 'discuss' && s['round'] == 2,
      'جولة ثانية بعد التعادل',
      timeout: const Duration(seconds: 15),
    );
    check(true, 'جولة ثانية بعد التعادل');

    host.client.skip();
    for (final player in players) {
      await player.phase('vote');
    }
    for (final player in players) {
      player.client.vote(player == impostor
          ? players.firstWhere((p) => p != impostor).id
          : impostor.id);
    }
    for (final player in players) {
      await player.phase('lastChance');
    }
    check(host.state['lastOutcome'] == 'caught', 'اللي ما يعرفش تشدّ');

    // تخمين من لاعب عادي ما يخدمش.
    players.firstWhere((p) => p != impostor).client.guess(word);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    check(host.state['phase'] == 'lastChance', 'تخمين غير اللي ما يعرفش مرفوض');

    impostor.client.guess(word);
    await host.phase('result');
    final result = host.state['result'] as Map<String, dynamic>;
    check(result['guessCorrect'] == true, 'التخمين الصحيح تعرّف عليه');
    check(result['winner'] == 'impostor', 'اللي ما يعرفش ربح بالتخمين');
    check(result['word'] == word, 'الكلمة في النتيجة هي نفسها');
  } finally {
    await closeAll(players);
  }
}

Future<void> scenarioManualEliminationWrongGuess(String url) async {
  stdout.writeln('سيناريو 2: تصويت يدوي، إقصاء غالط، تخمين غالط');
  final players = await makeRoom(url, ['سالم', 'ريم', 'يوسف', 'نور']);
  try {
    final host = players.first;
    host.client.setVoteTiming(VoteTiming.manual);
    await host.feed.until(
      (s) => s['voteTiming'] == 'manual',
      'توقيت يدوي',
    );
    check(true, 'صاحب الغرفة بدّل التوقيت ليدوي');

    final (impostor, _) = await startToDiscuss(players);
    check(host.state['endsAt'] == null, 'النقاش اليدوي بلا عدّاد');

    host.client.skip();
    for (final player in players) {
      await player.phase('vote');
    }
    // إقصاء لاعب بريء.
    final innocent = players.firstWhere((p) => p != impostor);
    for (final player in players) {
      player.client.vote(player == innocent ? impostor.id : innocent.id);
    }
    await host.phase('tally');
    check(host.state['lastOutcome'] == 'wrongElimination', 'إقصاء غالط');
    check(host.state['lastEliminatedId'] == innocent.id, 'المقصي هو البريء');
    final eliminated = (host.state['players'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .firstWhere((p) => p['id'] == innocent.id);
    check(eliminated['eliminated'] == true, 'المقصي معلّم eliminated');

    await host.feed.until(
      (s) => s['phase'] == 'discuss' && s['round'] == 2,
      'جولة ثانية بعد الإقصاء',
      timeout: const Duration(seconds: 15),
    );
    host.client.skip();
    final alive = players.where((p) => p != innocent).toList();
    for (final player in alive) {
      await player.phase('vote');
    }
    for (final player in alive) {
      player.client.vote(player == impostor
          ? alive.firstWhere((p) => p != impostor).id
          : impostor.id);
    }
    await host.phase('lastChance');
    impostor.client.guess('كلمة غالطة تماما');
    await host.phase('result');
    final result = host.state['result'] as Map<String, dynamic>;
    check(result['guessCorrect'] == false, 'التخمين الغالط تعرّف عليه');
    check(result['winner'] == 'crew', 'الجماعة ربحت بعد تخمين غالط');
    check(result['caught'] == true, 'اللي ما يعرفش كان متشدّد');
  } finally {
    await closeAll(players);
  }
}

Future<void> scenarioNoVoteAndRejoinByToken(String url) async {
  stdout.writeln('سيناريو 3: من غير تصويت، رجوع بالتوكن برك');
  final players = await makeRoom(url, ['عمر', 'ليلى', 'كريم', 'سلمى']);
  try {
    final host = players.first;
    host.client.setVoteTiming(VoteTiming.none);
    await host.feed.until((s) => s['voteTiming'] == 'none', 'بلا تصويت');
    check(true, 'صاحب الغرفة اختار من غير تصويت');

    host.client.start();
    for (final player in players) {
      await player.phase('reveal');
    }
    // الرجوع بالتوكن برك: الاسم وحدو ما يسرقش البلاصة.
    final third = players[2];
    final code = '${host.state['code']}';
    final thirdId = third.id;
    final thirdToken = third.token;
    await third.close();
    await host.feed.until(
      (s) => (s['players'] as List<dynamic>).any(
        (p) =>
            (p as Map<String, dynamic>)['id'] == thirdId &&
            p['online'] == false,
      ),
      'الثالث offline',
    );
    third.client = await connectRetry(url);
    third.feed = Feed(third.client);
    third.client.rejoin(code, third.name, '');
    await Future<void>.delayed(const Duration(milliseconds: 400));
    check(third.feed.latest == null, 'الرجوع بالاسم برك مرفوض');
    check(third.feed.errors.isNotEmpty, 'السيرفر رجّع خطأ لسرقة البلاصة');
    third.client.rejoin(code, third.name, thirdToken);
    await third.phase('reveal');
    check(third.id == thirdId, 'الرجوع بالتوكن لنفس البلاصة');

    for (final player in players) {
      player.client.ready();
    }
    for (final player in players) {
      await player.phase('discuss');
    }
    host.client.skip();
    await host.phase('result');
    check(host.state['lastOutcome'] == 'noVote', 'النتيجة بلا تصويت');
    final result = host.state['result'] as Map<String, dynamic>;
    check(result['winner'] == 'impostor', 'بلا تصويت اللي ما يعرفش يربح');
    check(result['impostorId'] != null, 'النتيجة تكشف اللي ما يعرفش');
  } finally {
    await closeAll(players);
  }
}

Future<void> checkHealth(String host, int port) async {
  final http = HttpClient();
  try {
    final request = await http.get(host, port, '/health');
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    final health = jsonDecode(body) as Map<String, dynamic>;
    check(
        response.statusCode == 200 && health['ok'] == true, '/health يردّ ok');
    check(health['version'] == protocolVersion,
        '/health version = $protocolVersion');
    check(
      (health['features'] as List<dynamic>).contains('voteTiming'),
      '/health يعلن على voteTiming',
    );
  } finally {
    http.close();
  }
}

Future<void> main(List<String> args) async {
  OnlineServer? server;
  final String url;
  if (args.isEmpty) {
    server = await OnlineServer.start(host: '127.0.0.1', port: 0);
    url = '127.0.0.1:${server.port}';
    await checkHealth('127.0.0.1', server.port);
  } else {
    url = args.first;
  }
  try {
    await scenarioTieAndCorrectGuess(url);
    await scenarioManualEliminationWrongGuess(url);
    await scenarioNoVoteAndRejoinByToken(url);
    stdout.writeln('PASS');
  } finally {
    await server?.close();
  }
}
