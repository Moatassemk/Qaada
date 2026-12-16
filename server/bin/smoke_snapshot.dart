// تجربة الحفظ والاسترجاع: نبداو لعبة، نخلّيوها وسط الليل، ونسكّرو
// السيرفر. بعد restart نتأكدو الغرفة والأدوار رجعو.
//
//   dart run bin/smoke_snapshot.dart save  ws://127.0.0.1:8092 ../build/state_test.json
//   dart run bin/smoke_snapshot.dart verify ws://127.0.0.1:8092 ../build/state_test.json
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:qaada_core/loup_client.dart';

Future<Map<String, dynamic>> waitFor(
  LoupClient client,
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

Future<String> waitToken(LoupClient client) async {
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
  final path = args.length > 2 ? args[2] : '../build/state_test.json';
  final host = await LoupClient.connect(url);
  final bots = <LoupClient>[];
  try {
    if (mode == 'save') {
      final lobbyFuture = waitFor(host, (s) => s['code'] != null);
      host.create('معتز');
      final token = await waitToken(host);
      final lobby = await lobbyFuture;
      final code = '${lobby['code']}';
      check(RegExp(r'^\d{4,6}$').hasMatch(code), 'كود الغرفة $code');
      final fullFuture =
          waitFor(host, (s) => (s['players'] as List).length == 6);
      for (var i = 2; i <= 6; i++) {
        final bot = await LoupClient.connect(url);
        final joined = waitFor(bot, (s) => s['you'] != null);
        bot.join(code, 'لاعب$i');
        await joined;
        bots.add(bot);
      }
      await fullFuture;
      final revealFuture = waitFor(host, (s) => '${s['phase']}' == 'reveal');
      host.start();
      await revealFuture;
      final nightFuture = waitFor(host, (s) => '${s['phase']}' == 'night');
      host.ready();
      for (final bot in bots) {
        bot.ready();
      }
      final night = await nightFuture;
      final me = night['you'] as Map;
      final out = {
        'code': code,
        'token': token,
        'hostId': me['id'],
        'role': me['role'],
        'night': night['night'],
        'step': (night['step'] as Map?)?['kind'],
        'players': (night['players'] as List).length,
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
        ((state['players'] as List).length) == (saved['players'] as int),
        'نفس عدد اللاعبين (${(state['players'] as List).length})',
      );
      final me = state['you'] as Map;
      check('${me['id']}' == '${saved['hostId']}', 'نفس البلاصة (rejoin)');
      check(
        '${me['role']}' == '${saved['role']}',
        'نفس الدور (${me['role']})',
      );
      final phase = '${state['phase']}';
      final okPhase = phase == 'night' ||
          phase == 'morning' ||
          phase == 'hunterShot' ||
          phase == 'discuss' ||
          phase == 'vote' ||
          phase == 'tally' ||
          phase == 'result';
      check(okPhase, 'اللعبة كمّلت من نفس المرحلة ($phase)');
      check(
        ((state['night'] as int?) ?? 0) >= (saved['night'] as int),
        'الليلة ما رجعتش للوراء (${state['night']})',
      );
      if (phase == 'night' && me['canAct'] == true) {
        final step = (state['step'] as Map?)?['kind'];
        final alive = (state['players'] as List).cast<Map>();
        final target = alive
            .where((p) => p['alive'] == true)
            .map((p) => '${p['id']}')
            .firstWhere((id) => id != '${me['id']}', orElse: () => '');
        if (step == 'seer' &&
            target.isNotEmpty &&
            !(me['seerSeen'] as List).any((e) => '${(e as Map)['id']}' == target)) {
          host.act({'step': 'seer', 'target': target});
          stdout.writeln('PASS — اللعب كمّل بعد الاسترجاع (seer)');
        }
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
