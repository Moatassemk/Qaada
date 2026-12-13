// تجربة كاملة على السيرفر الحقيقي: 3 لاعبين، كلمة، تصويت، نتيجة.
//
//   dart run bin/smoke.dart
import 'dart:async';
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
    client.errors.listen((error) => stderr.writeln('خطأ من السيرفر: $error'));
  }

  Map<String, dynamic>? latest;
  final List<_Waiter> _waiters = [];

  Future<Map<String, dynamic>> until(
    bool Function(Map<String, dynamic>) test,
    String label,
  ) {
    final current = latest;
    if (current != null && test(current)) return Future.value(current);
    final waiter = _Waiter(test, Completer<Map<String, dynamic>>());
    _waiters.add(waiter);
    return waiter.completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => throw StateError('وقت فات: $label'),
    );
  }
}

bool _samePhase(Map<String, dynamic> state, String phase) =>
    state['phase'] == phase;

int _players(Map<String, dynamic> state) =>
    (state['players'] as List<dynamic>).length;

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

Future<void> main(List<String> args) async {
  OnlineServer? server;
  final String url;
  if (args.isEmpty) {
    server = await OnlineServer.start(host: '127.0.0.1', port: 0);
    url = '127.0.0.1:${server.port}';
  } else {
    url = args.first;
  }
  final clients = <RoomClient>[];
  try {
    final a = await connectRetry(url);
    final b = await connectRetry(url);
    final c = await connectRetry(url);
    clients.addAll([a, b, c]);
    final fa = Feed(a), fb = Feed(b), fc = Feed(c);

    a.create('الأول');
    final created = await fa.until((s) => _players(s) == 1, 'غرفة');
    final code = '${created['code']}';
    stdout.writeln('غرفة $code');

    b.join(code, 'الثاني');
    c.join(code, 'الثالث');
    await fa.until((s) => _players(s) == 3, '3 لاعبين');
    await fb.until((s) => _players(s) == 3, '3 لاعبين للثاني');
    await fc.until((s) => _players(s) == 3, '3 لاعبين للثالث');

    a.start();
    final reveal = await fa.until((s) => _samePhase(s, 'reveal'), 'كشف');
    await fb.until((s) => _samePhase(s, 'reveal'), 'كشف للثاني');
    await fc.until((s) => _samePhase(s, 'reveal'), 'كشف للثالث');

    String? word;
    for (final state in [reveal, fb.latest!, fc.latest!]) {
      final you = state['you'] as Map<String, dynamic>;
      if (you['role'] == 'crew' && you['word'] is String) {
        word = you['word'] as String;
      }
    }
    if (word == null) throw StateError('ما لقيناش الكلمة عند لاعب عادي');
    stdout.writeln('الكلمة: $word');

    // الثاني يقطع، يرجع بنفس التوكن، واللعبة ما تبدّلتش.
    final tokenB =
        (fb.latest!['you'] as Map<String, dynamic>)['token'] as String;
    final phaseBefore = fb.latest!['phase'];
    await b.close();
    final b2 = await connectRetry(url);
    clients.add(b2);
    final fb2 = Feed(b2);
    b2.rejoin(code, 'الثاني', tokenB);
    final back = await fa.until(
      (s) => (s['players'] as List<dynamic>).any(
        (p) =>
            (p as Map<String, dynamic>)['name'] == 'الثاني' &&
            p['online'] == true,
      ),
      'الثاني رجع',
    );
    if (back['phase'] != phaseBefore) {
      throw StateError('اللعبة تبدّلت كي الثاني رجع');
    }
    if (back['you'] == null) throw StateError('صورة اللاعب ناقصة');
    stdout.writeln('الثاني رجع لنفس البلاصة');

    a.ready();
    b2.ready();
    c.ready();
    await fa.until((s) => _samePhase(s, 'discuss'), 'نقاش');
    a.skip();
    await fa.until((s) => _samePhase(s, 'vote'), 'تصويت');
    await fb2.until((s) => _samePhase(s, 'vote'), 'تصويت للثاني');

    void voteForSomeoneElse(Feed feed, RoomClient client) {
      final state = feed.latest!;
      final myId = (state['you'] as Map<String, dynamic>)['id'];
      final players =
          (state['players'] as List<dynamic>).cast<Map<String, dynamic>>();
      final target = players.firstWhere((p) => p['id'] != myId)['id'];
      client.vote('$target');
    }

    voteForSomeoneElse(fa, a);
    voteForSomeoneElse(fb2, b2);
    voteForSomeoneElse(fc, c);

    final result = await fa.until((s) => _samePhase(s, 'result'), 'نتيجة');
    final info = result['result'] as Map<String, dynamic>;
    if (info['word'] != word) {
      throw StateError('الكلمة في النتيجة مختلفة: ${info['word']}');
    }
    if (info['impostorId'] == null) {
      throw StateError('ما فماش برّا السالفة في النتيجة');
    }
    stdout.writeln(
      'النتيجة: $word · الغريب ${info['impostorName']} · '
      '${info['caught'] == true ? 'لقاوه' : 'هرب'}',
    );
    stdout.writeln('PASS');
  } finally {
    for (final client in clients) {
      await client.close();
    }
    final local = server;
    if (local != null) await local.close();
  }
}
