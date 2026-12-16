// تجربة كاملة لغرفة «شكون ما يعرفش؟» بـ3 لاعبين على السيرفر الحي:
// إنشاء، انضمام، كشف، نقاش، تصويت، فرصة أخيرة، نتيجة، ورجوع بالتوكن.
//
//   dart run bin/smoke_classic3.dart wss://qaada-online.onrender.com
import 'dart:async';
import 'dart:io';

import 'package:qaada_core/qaada_core.dart';

class Player {
  Player(this.name, this.client);

  final String name;
  RoomClient client;
  Map<String, dynamic>? state;
  final List<String> errors = [];
  final List<Completer<Map<String, dynamic>>> _waiters = [];
  final List<bool Function(Map<String, dynamic>)> _tests = [];

  Future<void> listen() async {
    client.states.listen((s) {
      state = s;
      for (var i = 0; i < _waiters.length; i++) {
        if (_tests[i](s)) {
          final c = _waiters.removeAt(i);
          _tests.removeAt(i);
          c.complete(s);
          break;
        }
      }
    });
    client.errors.listen(errors.add);
  }

  Future<Map<String, dynamic>> until(
    bool Function(Map<String, dynamic>) test,
    String label, {
    Duration timeout = const Duration(seconds: 20),
  }) {
    final current = state;
    if (current != null && test(current)) return Future.value(current);
    final c = Completer<Map<String, dynamic>>();
    _waiters.add(c);
    _tests.add(test);
    return c.future.timeout(
      timeout,
      onTimeout: () => throw StateError('وقت فات: $label'),
    );
  }

  Map<String, dynamic> get you => state!['you'] as Map<String, dynamic>;
  String get id => '${you['id']}';
  String get token => '${you['token']}';
  bool get isImpostor => you['role'] == 'impostor';
  String? get word => you['word'] as String?;

  Future<void> close() async {
    try {
      await client.close();
    } on Object {
      // ديجا مسكّر.
    }
  }
}

var _failures = 0;

void check(bool ok, String label) {
  stdout.writeln('${ok ? 'PASS' : 'FAIL'} — $label');
  if (!ok) _failures++;
}

Future<RoomClient> connect(String url) async {
  Object? last;
  for (var i = 0; i < 3; i++) {
    try {
      return await RoomClient.connect(url,
          timeout: const Duration(seconds: 60));
    } on Object catch (error) {
      last = error;
      await Future<void>.delayed(const Duration(seconds: 3));
    }
  }
  throw StateError('ما قدرناش نتصلو: $last');
}

Future<void> main(List<String> args) async {
  final url = args.isNotEmpty ? args.first : 'wss://qaada-online.onrender.com';
  stdout.writeln('شكون ما يعرفش؟ (3 لاعبين): $url');
  final players = <Player>[];
  try {
    for (final name in ['معتز', 'أمين', 'سارة']) {
      final p = Player(name, await connect(url));
      await p.listen();
      players.add(p);
    }
    final host = players.first;
    host.client.create(host.name);
    final created = await host.until(
      (s) => s['code'] != null,
      'إنشاء الغرفة',
    );
    final code = '${created['code']}';
    check(RegExp(r'^\d{6}$').hasMatch(code), 'كود الغرفة 6 أرقام: $code');
    for (final p in players.skip(1)) {
      p.client.join(code, p.name);
    }
    for (final p in players) {
      await p.until(
        (s) => (s['players'] as List).length == 3,
        'انضمام ${p.name}',
      );
    }
    check(true, 'الثلاثة في اللوبي');

    host.client.start();
    for (final p in players) {
      await p.until((s) => s['phase'] == 'reveal', 'كشف ${p.name}');
    }
    final impostor = players.firstWhere((p) => p.isImpostor);
    final crew = players.where((p) => !p.isImpostor).toList();
    final word = crew.first.word;
    check(impostor.word == null, 'الكلمة ما وصلتش للغريب');
    check(word != null && word.isNotEmpty, 'البقية شافو الكلمة ($word)');

    // لاعب يقطع ويرجع بالتوكن في وسط الكشف.
    final leaver = players[2];
    final leaverId = leaver.id;
    final leaverToken = leaver.token;
    await leaver.close();
    await host.until(
      (s) => (s['players'] as List).any(
        (p) => (p as Map)['id'] == leaverId && p['online'] == false,
      ),
      'اللاعب الثالث offline',
    );
    leaver.client = await connect(url);
    leaver.state = null;
    await leaver.listen();
    leaver.client.rejoin(code, leaver.name, leaverToken);
    await leaver.until((s) => s['phase'] == 'reveal', 'رجوع الثالث');
    check(leaver.id == leaverId, 'الرجوع بالتوكن لنفس البلاصة');

    for (final p in players) {
      p.client.ready();
    }
    for (final p in players) {
      await p.until((s) => s['phase'] == 'discuss', 'نقاش ${p.name}');
    }
    check(true, 'مرحلة النقاش');
    host.client.skip();
    for (final p in players) {
      await p.until((s) => s['phase'] == 'vote', 'تصويت ${p.name}');
    }
    check(true, 'مرحلة التصويت');

    for (final p in players) {
      p.client.vote(p == impostor ? crew.first.id : impostor.id);
    }
    for (final p in players) {
      await p.until((s) => s['phase'] == 'lastChance', 'فرصة أخيرة ${p.name}');
    }
    check(host.state!['lastOutcome'] == 'caught', 'الغريب تشدّ');

    impostor.client.guess('كلمة غالطة تماما');
    for (final p in players) {
      await p.until((s) => s['phase'] == 'result', 'نتيجة ${p.name}');
    }
    final result = host.state!['result'] as Map<String, dynamic>;
    check(result['winner'] == 'crew', 'الجماعة ربحو بعد تخمين غالط');
    check(result['guessCorrect'] == false, 'التخمين الغالط تعرّف عليه');
    check(result['word'] == word, 'الكلمة في النتيجة صحيحة');
    check(result['impostorId'] == impostor.id, 'الغريب في النتيجة صحيح');
    check(
      players.every((p) => p.errors.isEmpty),
      'ما فماش أخطاء من السيرفر',
    );
  } on Object catch (error) {
    _failures++;
    stdout.writeln('FAIL — استثناء: $error');
  } finally {
    for (final p in players) {
      await p.close();
    }
    stdout.writeln(_failures == 0 ? 'PASS الكل' : 'FAIL $_failures');
    exit(_failures == 0 ? 0 : 1);
  }
}
