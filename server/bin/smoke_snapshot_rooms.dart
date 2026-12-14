// تجربة حفظ غرف «شكون ما يعرفش؟»: نبداو لعبة مع 4 لاعبين، نوقفوها
// وسط التصويت، نسكّرو السيرفر، ومن بعد restart نتأكدو رجعت.
//
//   dart run bin/smoke_snapshot_rooms.dart save   ws://127.0.0.1:8092 ../build/rooms_handoff.json
//   dart run bin/smoke_snapshot_rooms.dart verify ws://127.0.0.1:8092 ../build/rooms_handoff.json
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:qaada_core/room_client.dart';

Future<Map<String, dynamic>> waitFor(
  RoomClient client,
  bool Function(Map<String, dynamic>) test, {
  Duration timeout = const Duration(seconds: 25),
}) async {
  final done = Completer<Map<String, dynamic>>();
  late StreamSubscription<Map<String, dynamic>> sub;
  sub = client.states.listen((state) {
    if (!done.isCompleted && test(state)) {
      done.complete(state);
      sub.cancel();
    }
  });
  return done.future.timeout(timeout);
}

Future<String> waitToken(RoomClient client) async {
  final deadline = DateTime.now().add(const Duration(seconds: 20));
  while (DateTime.now().isBefore(deadline)) {
    final token = client.token;
    if (token != null) return token;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  throw StateError('ما جاناش token');
}

var _failures = 0;

void check(bool ok, String label) {
  stdout.writeln('${ok ? 'PASS' : 'FAIL'} — $label');
  if (!ok) _failures++;
}

Future<void> main(List<String> args) async {
  final mode = args.isNotEmpty ? args[0] : 'save';
  final url = args.length > 1 ? args[1] : 'ws://127.0.0.1:8092';
  final path = args.length > 2 ? args[2] : '../build/rooms_handoff.json';
  final host = await RoomClient.connect(url);
  final bots = <RoomClient>[];
  try {
    if (mode == 'save') {
      final lobbyFuture = waitFor(host, (s) => s['code'] != null);
      host.create('معتز');
      final token = await waitToken(host);
      final code = '${(await lobbyFuture)['code']}';
      final full = waitFor(host, (s) => (s['players'] as List).length == 4);
      for (var i = 2; i <= 4; i++) {
        final bot = await RoomClient.connect(url);
        final joined = waitFor(bot, (s) => s['you'] != null);
        bot.join(code, 'لاعب$i');
        await joined;
        bots.add(bot);
      }
      await full;
      final reveal = waitFor(host, (s) => '${s['phase']}' == 'reveal');
      host.start();
      await reveal;
      final discuss = waitFor(host, (s) => '${s['phase']}' == 'discuss');
      host.ready();
      for (final bot in bots) {
        bot.ready();
      }
      await discuss;
      final vote = waitFor(host, (s) => '${s['phase']}' == 'vote');
      host.skip();
      final voting = await vote;
      final me = voting['you'] as Map;
      final target = (voting['players'] as List)
          .cast<Map>()
          .map((p) => '${p['id']}')
          .firstWhere((id) => id != '${me['id']}');
      host.vote(target);
      final out = {
        'code': code,
        'token': token,
        'hostId': me['id'],
        'role': me['role'],
        'word': me['word'],
        'round': voting['round'],
        'players': (voting['players'] as List).length,
      };
      File(path).writeAsStringSync(jsonEncode(out));
      stdout.writeln('SAVED ${jsonEncode(out)}');
    } else {
      final saved = Map<String, dynamic>.from(
        jsonDecode(File(path).readAsStringSync()) as Map,
      );
      final stateFuture = waitFor(host, (s) => s['phase'] != null);
      host.rejoin('${saved['code']}', 'معتز', '${saved['token']}');
      final state = await stateFuture;
      check('${state['code']}' == '${saved['code']}', 'نفس كود الغرفة');
      check(
        (state['players'] as List).length == (saved['players'] as int),
        'نفس عدد اللاعبين (${(state['players'] as List).length})',
      );
      final me = state['you'] as Map;
      check('${me['id']}' == '${saved['hostId']}', 'نفس البلاصة (rejoin)');
      check('${me['role']}' == '${saved['role']}', 'نفس الدور (${me['role']})');
      check('${me['word']}' == '${saved['word']}', 'نفس الكلمة');
      check((state['round'] as int) >= (saved['round'] as int), 'الجولة ما رجعتش');
      final phase = '${state['phase']}';
      check(
        const ['vote', 'tally', 'lastChance', 'result'].contains(phase),
        'اللعبة كمّلت من نفس المرحلة ($phase)',
      );
      if (phase == 'vote' && me['voted'] != true) {
        final target = (state['players'] as List)
            .cast<Map>()
            .where((p) => p['eliminated'] != true)
            .map((p) => '${p['id']}')
            .firstWhere((id) => id != '${me['id']}');
        final voted = waitFor(host, (s) => (s['you'] as Map)['voted'] == true);
        host.vote(target);
        await voted;
        stdout.writeln('PASS — التصويت كمّل بعد الاسترجاع');
      }
    }
  } on Object catch (error) {
    _failures++;
    stdout.writeln('FAIL — استثناء: $error');
  } finally {
    await host.close();
    for (final bot in bots) {
      await bot.close();
    }
    stdout.writeln(_failures == 0 ? 'PASS الكل' : 'FAIL $_failures');
    exit(_failures == 0 ? 0 : 1);
  }
}
