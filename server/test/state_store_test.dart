import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../lib/state_store.dart';

Future<HttpServer> fakeUpstash(
  Map<String, String> data, {
  String token = 'secret',
  void Function()? onSet,
}) async {
  final server = await HttpServer.bind('127.0.0.1', 0);
  server.listen((request) async {
    final auth = request.headers.value(HttpHeaders.authorizationHeader);
    if (auth != 'Bearer $token') {
      request.response.statusCode = HttpStatus.unauthorized;
      await request.response.close();
      return;
    }
    final segments = request.uri.pathSegments;
    request.response.headers.contentType = ContentType.json;
    if (request.method == 'POST' &&
        segments.length == 2 &&
        segments[0] == 'set') {
      data[segments[1]] = await utf8.decoder.bind(request).join();
      onSet?.call();
      request.response.write(jsonEncode({'result': 'OK'}));
    } else if (request.method == 'GET' &&
        segments.length == 2 &&
        segments[0] == 'get') {
      request.response.write(jsonEncode({'result': data[segments[1]]}));
    } else {
      request.response.statusCode = HttpStatus.notFound;
    }
    await request.response.close();
  });
  return server;
}

void main() {
  test('Upstash: write و read عبر REST', () async {
    final data = <String, String>{};
    var sets = 0;
    final server = await fakeUpstash(data, onSet: () => sets++);
    final store = UpstashStateStore(
      url: 'http://127.0.0.1:${server.port}/',
      token: 'secret',
      key: 'qaada/loup',
    );
    expect(store.kind, 'upstash');
    expect(await store.read(), isNull);
    await store.write('{"version":1,"rooms":[]}');
    expect(sets, 1);
    expect(data['qaada/loup'], '{"version":1,"rooms":[]}');
    expect(await store.read(), '{"version":1,"rooms":[]}');
    await store.close();
    await server.close(force: true);
  });

  test('Upstash: توكن غالط يرجع خطأ', () async {
    final server = await fakeUpstash(<String, String>{});
    final store = UpstashStateStore(
      url: 'http://127.0.0.1:${server.port}',
      token: 'wrong',
    );
    await expectLater(store.read(), throwsA(isA<HttpException>()));
    await store.close();
    await server.close(force: true);
  });

  test('الملف: write ذرّي و read، وملف ما موجودش يرجع null', () async {
    final dir = await Directory.systemTemp.createTemp('qaada_store_');
    addTearDown(() => dir.delete(recursive: true));
    final store = FileStateStore(File('${dir.path}/nested/state.json'));
    expect(await store.read(), isNull);
    await store.write('{"rooms":[1]}');
    expect(await store.read(), '{"rooms":[1]}');
    await store.write('{"rooms":[2]}');
    expect(await store.read(), '{"rooms":[2]}');
  });

  test('البيئة: URL+TOKEN معناها upstash، و off تسكّر الحفظ', () {
    final remote = stateStoreFromEnv(environment: {
      'QAADA_STATE_URL': 'https://abc.upstash.io/',
      'QAADA_STATE_TOKEN': 'tok',
    });
    expect(remote?.kind, 'upstash');
    final local =
        stateStoreFromEnv(environment: {'QAADA_STATE_FILE': 'x.json'});
    expect(local?.kind, 'file');
    expect(stateStoreFromEnv(environment: {'QAADA_STATE_FILE': 'off'}), isNull);
    expect(stateStoreFromEnv(environment: {'QAADA_STATE_FILE': ' '}), isNull);
    final wrapped = stateStoreFromEnv(environment: {
      'QAADA_STATE_URL': 'https://abc.upstash.io',
      'QAADA_STATE_TOKEN': 'tok',
    }) as FallbackStateStore;
    expect((wrapped.primary as UpstashStateStore).key, 'qaada:loup');
    expect(wrapped.configuredKind, 'upstash');
  });

  group('بديل محلّي ما يمسحش صورة أحدث في Upstash', () {
    /// الأساسي يطيّح كان [down]؛ البديل ملف حقيقي.
    late bool down;
    late Map<String, String> remoteData;
    late HttpServer server;

    Future<FallbackStateStore> store() async {
      remoteData = <String, String>{};
      down = false;
      server = await HttpServer.bind('127.0.0.1', 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        if (down) {
          request.response.statusCode = HttpStatus.serviceUnavailable;
          await request.response.close();
          return;
        }
        final segments = request.uri.pathSegments;
        request.response.headers.contentType = ContentType.json;
        if (request.method == 'POST' && segments.length == 2) {
          remoteData[segments[1]] = await utf8.decoder.bind(request).join();
          request.response.write(jsonEncode({'result': 'OK'}));
        } else if (request.method == 'GET' && segments.length == 2) {
          request.response.write(jsonEncode({'result': remoteData[segments[1]]}));
        } else {
          request.response.statusCode = HttpStatus.notFound;
        }
        await request.response.close();
      });
      final primary = UpstashStateStore(
        url: 'http://127.0.0.1:${server.port}/',
        token: 'secret',
        key: 'qaada:loup',
      );
      final dir = await Directory.systemTemp.createTemp('qaada_guard_');
      addTearDown(() async {
        await primary.close();
        await dir.delete(recursive: true);
      });
      return FallbackStateStore(
        primary,
        FileStateStore(File('${dir.path}/state.json')),
      );
    }

    test('بديل قديم ما يكتبش فوق صورة أحدث منّو', () async {
      final wrapped = await store();
      final newer = jsonEncode({'savedAt': 2000, 'rooms': [1]});
      remoteData['qaada:loup'] = newer;
      final older = jsonEncode({'savedAt': 1000, 'rooms': [9]});
      await wrapped.fallback!.write(older);
      // الأساسي طايح: الصورة نقراوها من البديل (قديمة).
      down = true;
      expect(await wrapped.read(), older);
      // الأساسي رجع: الكتابة التالية جاية من البديل، ما لازمش تمسح
      // الصورة الأحدث اللي في Upstash.
      down = false;
      await wrapped.write(older);
      expect(remoteData['qaada:loup'], newer);
    });

    test('بديل أحدث من الأساسي يكتب عادي', () async {
      final wrapped = await store();
      remoteData['qaada:loup'] = jsonEncode({'savedAt': 1000, 'rooms': []});
      final newer = jsonEncode({'savedAt': 3000, 'rooms': [2]});
      await wrapped.fallback!.write(newer);
      down = true;
      expect(await wrapped.read(), newer);
      down = false;
      await wrapped.write(newer);
      expect(remoteData['qaada:loup'], newer);
    });

    test('الكتابة العادية (موش من البديل) تخدم ديما', () async {
      final wrapped = await store();
      remoteData['qaada:loup'] = jsonEncode({'savedAt': 5000, 'rooms': []});
      final fresh = jsonEncode({'savedAt': 9000, 'rooms': [3]});
      await wrapped.write(fresh);
      expect(remoteData['qaada:loup'], fresh);
    });
  });
}
