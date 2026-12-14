// مخزن snapshot لغرف الذيب.
//
// - Upstash Redis (REST/HTTPS) إذا كان `QAADA_STATE_URL` و
//   `QAADA_STATE_TOKEN` موجودين: يبقى بعد deploy لأنّه خارج السيرفر.
// - وإلا ملف محلّي (`QAADA_STATE_FILE`، الافتراضي `data/loup_rooms.json`):
//   يخدم على VM، ويضيع على Render Free لأنّ القرص مؤقّت.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

abstract class StateStore {
  bool get enabled;
  String get kind;
  Future<String?> read();
  Future<void> write(String payload);
  Future<void> close() async {}
}

class FileStateStore implements StateStore {
  FileStateStore(this.file);

  final File file;

  @override
  bool get enabled => true;

  @override
  String get kind => 'file';

  @override
  Future<String?> read() async {
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  @override
  Future<void> write(String payload) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(payload, flush: true);
    if (await file.exists()) await file.delete();
    await temp.rename(file.path);
  }

  @override
  Future<void> close() async {}
}

/// Upstash Redis عبر REST: `POST {url}/set/{key}` و `GET {url}/get/{key}`
/// مع `Authorization: Bearer {token}`. ما يحتاجش حزمة زايدة.
class UpstashStateStore implements StateStore {
  UpstashStateStore({
    required String url,
    required this.token,
    this.key = 'qaada:loup',
    HttpClient? client,
  })  : baseUrl = url.replaceAll(RegExp(r'/+$'), ''),
        _client = client ?? HttpClient() {
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  final String baseUrl;
  final String token;
  final String key;
  final HttpClient _client;

  @override
  bool get enabled => true;

  @override
  String get kind => 'upstash';

  Uri _endpoint(String command) => Uri.parse(
        '$baseUrl/$command/${Uri.encodeComponent(key)}',
      );

  Future<Map<String, dynamic>> _call(
    String method,
    Uri uri, {
    String? body,
  }) async {
    final request = await _client.openUrl(method, uri);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    if (body != null) {
      final bytes = utf8.encode(body);
      request.headers.contentType = ContentType.text;
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'upstash ${response.statusCode}: $text',
        uri: uri,
      );
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map) throw FormatException('upstash: $text');
    return Map<String, dynamic>.from(decoded);
  }

  @override
  Future<String?> read() async {
    final result = await _call('GET', _endpoint('get'));
    final value = result['result'];
    if (value is String) return value;
    if (value is Map || value is List) return jsonEncode(value);
    return null;
  }

  @override
  Future<void> write(String payload) async {
    final result = await _call('POST', _endpoint('set'), body: payload);
    if ('${result['result']}' != 'OK') {
      throw HttpException('upstash set رفض: $result');
    }
  }

  @override
  Future<void> close() async {
    _client.close(force: true);
  }
}

/// يختار المخزن من متغيّرات البيئة. `null` معناها الحفظ مسكّر.
StateStore? stateStoreFromEnv({Map<String, String>? environment}) {
  final env = environment ?? Platform.environment;
  final url = (env['QAADA_STATE_URL'] ?? '').trim();
  final token = (env['QAADA_STATE_TOKEN'] ?? '').trim();
  if (url.isNotEmpty && token.isNotEmpty) {
    final key = (env['QAADA_STATE_KEY'] ?? '').trim();
    return UpstashStateStore(
      url: url,
      token: token,
      key: key.isEmpty ? 'qaada:loup' : key,
    );
  }
  final raw = env['QAADA_STATE_FILE'] ?? 'data/loup_rooms.json';
  final value = raw.trim();
  if (value.isEmpty || value.toLowerCase() == 'off') return null;
  return FileStateStore(File(value));
}
