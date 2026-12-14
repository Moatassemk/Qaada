// تجربة «ذيب في الحومة» أونلاين من طرف السيرفر: 6 لاعبين بوتات،
// لعب ليلة، تصويت، وقطع اتصال ورجوع لنفس البلاصة.
//
//   dart run bin/smoke_loup.dart
//   dart run bin/smoke_loup.dart wss://qaada-online.onrender.com
import 'dart:async';
import 'dart:io';

import 'package:qaada_core/loup_client.dart';

class Bot {
  Bot(this.name);

  final String name;
  LoupClient? client;
  Map<String, dynamic>? state;
  final List<String> phases = [];
  final Set<String> _acted = {};

  String? get id => (state?['you'] as Map?)?['id'] as String?;

  Map<String, dynamic>? get you => state?['you'] as Map<String, dynamic>?;

  Future<void> connect(String url, {String? code, String? token}) async {
    final connected = Completer<Map<String, dynamic>>();
    final c = await LoupClient.connect(url);
    client = c;
    c.states.listen((s) {
      state = s;
      final phase = '${s['phase']}';
      final night = s['night'];
      final step = (s['step'] as Map?)?['kind'];
      final label = '$phase/$night/$step';
      if (phases.isEmpty || phases.last != label) phases.add(label);
      if (!connected.isCompleted) connected.complete(s);
      _onState(s);
    });
    c.errors.listen((e) {
      if (e.contains('تسكّر') && !connected.isCompleted) {
        connected.completeError(StateError(e));
      }
    });
    if (token != null) {
      c.rejoin(code!, name, token);
    } else if (code != null) {
      c.join(code, name);
    } else {
      c.create(name);
    }
    await connected.future.timeout(const Duration(seconds: 20));
  }

  void _onState(Map<String, dynamic> s) {
    final c = client;
    if (c == null) return;
    final phase = '${s['phase']}';
    final me = you;
    if (phase == 'reveal' && me?['ready'] != true) c.ready();
    if (phase == 'discuss' && s['host'] == id) {
      final key = 'skip/${s['night']}';
      if (_acted.add(key)) {
        Timer(const Duration(seconds: 2), () {
          if (state?['phase'] == 'discuss') c.skip();
        });
      }
    }
    if (phase == 'vote' && me?['alive'] == true && me?['voted'] != true) {
      final target = (s['players'] as List)
          .cast<Map>()
          .where((p) => p['alive'] == true)
          .map((p) => '${p['id']}')
          .firstWhere((pid) => pid != id, orElse: () => '');
      if (target.isNotEmpty) c.vote(target);
    }
    if (phase == 'night' && me?['canAct'] == true) {
      final step = (s['step'] as Map?)?['kind'];
      final key = '$phase/${s['night']}/$step';
      if (_acted.add(key)) _act(c, s, '$step');
    }
  }

  void _act(LoupClient c, Map<String, dynamic> s, String step) {
    final me = you!;
    final wolfIds = {
      for (final e in (me['wolfIds'] as List?) ?? const []) '$e',
    };
    final alive = [
      for (final p in (s['players'] as List))
        if ((p as Map)['alive'] == true) Map<String, dynamic>.from(p),
    ];
    String? other() {
      for (final p in alive) {
        final pid = '${p['id']}';
        if (pid != id) return pid;
      }
      return null;
    }

    switch (step) {
      case 'thief':
        c.act({'step': 'thief'});
      case 'cupid':
        final ids = [for (final p in alive) '${p['id']}'];
        if (ids.length >= 2) {
          c.act({'step': 'cupid', 'a': ids[0], 'b': ids[1]});
        }
      case 'guard':
        final t = other();
        if (t != null) c.act({'step': 'guard', 'target': t});
      case 'wolves':
        final target = alive
            .map((p) => '${p['id']}')
            .firstWhere(
              (pid) => pid != id && !wolfIds.contains(pid),
              orElse: () => '',
            );
        if (target.isNotEmpty) c.act({'step': 'wolves', 'target': target});
      case 'loneWolf':
        c.act({'step': 'loneWolf'});
      case 'seer':
        final t = other();
        if (t != null) c.act({'step': 'seer', 'target': t});
      case 'witch':
        final victims = (me['witchVictims'] as List?) ?? const [];
        if (victims.isNotEmpty && me['healLeft'] == true) {
          c.act({'step': 'witch', 'heal': '${(victims.first as Map)['id']}'});
        } else {
          c.act({'step': 'witch'});
        }
    }
  }

  Future<void> close() async => client?.close();
}

Future<void> main(List<String> args) async {
  final url = args.isNotEmpty ? args.first : 'ws://127.0.0.1:8091';
  stdout.writeln('ذيب أونلاين: $url');
  final bots = [Bot('معتز'), Bot('أمين'), Bot('سارة'), Bot('ياسين'), Bot('نور'), Bot('حمدي')];
  var failures = 0;

  void check(bool ok, String label) {
    stdout.writeln('${ok ? 'PASS' : 'FAIL'} — $label');
    if (!ok) failures++;
  }

  try {
    await bots.first.connect(url);
    final code = '${bots.first.state!['code']}';
    check(RegExp(r'^\d{4}$').hasMatch(code), 'كود الغرفة 4 أرقام: $code');
    for (final bot in bots.skip(1)) {
      await bot.connect(url, code: code);
    }
    await Future<void>.delayed(const Duration(seconds: 1));
    check(
      bots.every((b) => b.state?['phase'] == 'lobby'),
      'الستّة في اللوبي',
    );
    final host = bots.first;
    host.client!.start();

    final deadline = DateTime.now().add(const Duration(seconds: 120));
    var rejoinDone = false;
    String? rejoinId;
    var rejoinNight = 0;
    var sawNight = false;
    var sawDeaths = false;
    var sawVote = false;

    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final phase = host.state?['phase'];
      if (phase == 'night') sawNight = true;
      if (((host.state?['deaths'] as List?) ?? const []).isNotEmpty) {
        sawDeaths = true;
      }
      if (phase == 'vote') sawVote = true;

      // قطع اتصال لاعب في وسط اللعبة، ورجوع بنفس التوكن.
      if (!rejoinDone && (phase == 'discuss' || phase == 'night')) {
        rejoinDone = true;
        final victim = bots[3];
        rejoinId = victim.id;
        rejoinNight = (victim.state?['night'] as int?) ?? 0;
        final token = victim.client!.token!;
        await victim.close();
        await Future<void>.delayed(const Duration(seconds: 2));
        final ghost = Bot('ياسين');
        await ghost.connect(url, code: code, token: token);
        check(ghost.id == rejoinId, 'الرجوع لنفس البلاصة (${ghost.id})');
        check(
          '${ghost.state!['code']}' == code,
          'نفس الغرفة بعد الرجوع',
        );
        await Future<void>.delayed(const Duration(seconds: 1));
        check(
          ((ghost.state?['night'] as int?) ?? 0) >= rejoinNight,
          'اللعبة ما تبدّلتش مرحلة (ليلة ${ghost.state?['night']})',
        );
        bots[3] = ghost;
      }
      if (phase == 'result') break;
    }

    final phase = '${host.state?['phase']}';
    final seen = [
      for (final bot in bots) ...bot.phases,
    ].join(' ');
    sawNight = sawNight || seen.contains('night/');
    sawVote = sawVote || seen.contains('vote/');
    check(sawNight, 'الليل بدا');
    check(sawDeaths, 'فما موت في اللعبة');
    check(sawVote, 'التصويت دار');
    check(
      phase == 'result' || phase == 'night' || phase == 'discuss' ||
          phase == 'vote' || phase == 'morning' || phase == 'tally',
      'الغرفة مازالت حيّة بعد الرجوع (phase=$phase)',
    );
    check(rejoinDone, 'اختبار قطع الاتصال تم');
  } on Object catch (error) {
    failures++;
    stdout.writeln('FAIL — استثناء: $error');
  } finally {
    for (final bot in bots) {
      await bot.close();
    }
    stdout.writeln(failures == 0 ? 'PASS الكل' : 'FAIL $failures');
    exit(failures == 0 ? 0 : 1);
  }
}
