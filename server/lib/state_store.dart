// مخزن snapshot للغرف (اللعبتين في payload واحد).
//
// - Upstash Redis (REST/HTTPS) إذا كان `QAADA_STATE_URL` و
//   `QAADA_STATE_TOKEN` موجودين: يبقى بعد deploy لأنّه خارج السيرفر.
//   كان Upstash طاح، نكتبو في الملف المحلّي ونعلنو التدهور في
//   /health بدل ما نضيّعو الحفظ بصمت.
// - وإلا ملف محلّي (`QAADA_STATE_FILE`، الافتراضي `data/loup_rooms.json`):
//   يخدم على VM، ويضيع على Render Free لأنّ القرص مؤقّت.
// - إعداد ناقص (URL بلا TOKEN ولا العكس) ما عادش يطيح للملف بصمت:
//   التحذير يظهر في اللوغ وفي /health (`storageWarning`).
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

abstract class StateStore {
  bool get enabled;

  /// المخزن المستعمل بالحق توّا (يتبدّل كان الأساسي طاح).
  String get kind;

  /// المخزن اللي تطلب في الإعدادات.
  String get configuredKind => kind;

  /// الأساسي طايح ونخدمو بالبديل.
  bool get degraded => false;

  /// تحذير إعدادات (بلا أسرار) ولا null.
  String? get warning => null;

  DateTime? get lastSuccessAt;
  DateTime? get lastErrorAt;

  Future<String?> read();
  Future<void> write(String payload);

  /// يحفظ نسخة من snapshot فاسد قبل ما يتعوّض، للتحقيق اليدوي.
  Future<void> writeCorruptBackup(String payload) async {}

  Future<void> close() async {}
}

class FileStateStore implements StateStore {
  FileStateStore(this.file, {this.warning});

  final File file;

  @override
  final String? warning;

  DateTime? _lastSuccessAt;
  DateTime? _lastErrorAt;
  int _counter = 0;

  @override
  bool get enabled => true;

  @override
  String get kind => 'file';

  @override
  String get configuredKind => warning == null ? 'file' : 'upstash-incomplete';

  @override
  bool get degraded => warning != null;

  @override
  DateTime? get lastSuccessAt => _lastSuccessAt;

  @override
  DateTime? get lastErrorAt => _lastErrorAt;

  File get _backup => File('${file.path}.bak');

  @override
  Future<String?> read() async {
    try {
      if (await file.exists()) {
        final text = await file.readAsString();
        _lastSuccessAt = DateTime.now();
        return text;
      }
      if (await _backup.exists()) {
        final text = await _backup.readAsString();
        _lastSuccessAt = DateTime.now();
        return text;
      }
      return null;
    } on Object {
      _lastErrorAt = DateTime.now();
      rethrow;
    }
  }

  @override
  Future<void> write(String payload) async {
    try {
      await file.parent.create(recursive: true);
      // ملف مؤقت فريد لكل كتابة: كتابتين متوازيتين ما يدوسوش بعضهم.
      final temp = File(
        '${file.path}.tmp-$pid-${_counter++}-'
        '${Random().nextInt(1 << 30)}',
      );
      await temp.writeAsString(payload, flush: true);
      // نسخة احتياطية من السابق قبل التعويض الذرّي.
      if (await file.exists()) {
        try {
          await file.copy(_backup.path);
        } on Object {
          // الاحتياطية أحسن جهد: ما تمنعش الحفظ الأساسي.
        }
      }
      try {
        await temp.rename(file.path);
      } on FileSystemException {
        // ويندوز: rename ما يعوّضش ملف موجود.
        if (await file.exists()) await file.delete();
        await temp.rename(file.path);
      }
      _lastSuccessAt = DateTime.now();
    } on Object {
      _lastErrorAt = DateTime.now();
      rethrow;
    }
  }

  @override
  Future<void> writeCorruptBackup(String payload) async {
    try {
      await file.parent.create(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await File('${file.path}.corrupt-$stamp')
          .writeAsString(payload, flush: true);
    } on Object {
      // أحسن جهد برك.
    }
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

  DateTime? _lastSuccessAt;
  DateTime? _lastErrorAt;

  @override
  bool get enabled => true;

  @override
  String get kind => 'upstash';

  @override
  String get configuredKind => 'upstash';

  @override
  bool get degraded => false;

  @override
  String? get warning => null;

  @override
  DateTime? get lastSuccessAt => _lastSuccessAt;

  @override
  DateTime? get lastErrorAt => _lastErrorAt;

  Uri _endpoint(String command, [String? k]) => Uri.parse(
        '$baseUrl/$command/${Uri.encodeComponent(k ?? key)}',
      );

  Future<Map<String, dynamic>> _call(
    String method,
    Uri uri, {
    String? body,
  }) async {
    try {
      final request = await _client.openUrl(method, uri);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      if (body != null) {
        final bytes = utf8.encode(body);
        request.headers.contentType = ContentType.text;
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response =
          await request.close().timeout(const Duration(seconds: 15));
      final text = await response.transform(utf8.decoder).join();
      if (response.statusCode != HttpStatus.ok) {
        // ما نرجّعوش جسم الجواب في الخطأ: ينجّم يحمل تفاصيل حساب.
        throw HttpException('upstash ${response.statusCode}', uri: uri);
      }
      final decoded = jsonDecode(text);
      if (decoded is! Map) {
        throw const FormatException('upstash: جواب ما تفهمش');
      }
      _lastSuccessAt = DateTime.now();
      return Map<String, dynamic>.from(decoded);
    } on Object {
      _lastErrorAt = DateTime.now();
      rethrow;
    }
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
      _lastErrorAt = DateTime.now();
      throw const HttpException('upstash set رفض');
    }
  }

  @override
  Future<void> writeCorruptBackup(String payload) async {
    try {
      await _call('POST', _endpoint('set', '$key:corrupt'), body: payload);
    } on Object {
      // أحسن جهد برك.
    }
  }

  @override
  Future<void> close() async {
    _client.close(force: true);
  }
}

/// أساسي (Upstash) + بديل محلّي: كان الأساسي فشل في القراءة/الكتابة،
/// نخدمو بالبديل ونعلنو `degraded` في /health. أول نجاح للأساسي
/// يرجّع الحالة عادية.
class FallbackStateStore implements StateStore {
  FallbackStateStore(this.primary, this.fallback);

  final StateStore primary;
  final StateStore? fallback;
  bool _degraded = false;

  /// آخر صورة نقراها من البديل المحلّي (بعد فشل الأساسي).
  ///
  /// على Render القرص مؤقّت، فالملف هذا ينجّم يكون فارغ ولا قديم. كان
  /// الأساسي رجع، لازمنا نتأكدو بلي ما فماش صورة أحدث منّو قبل ما
  /// نكتبو فوقو — وإلا عطب عابر في Upstash يمسح غرف حيّة.
  DateTime? _fallbackReadAt;

  @override
  bool get enabled => true;

  @override
  String get kind => _degraded && fallback != null
      ? '${primary.kind}-degraded-file'
      : primary.kind;

  @override
  String get configuredKind => primary.configuredKind;

  @override
  bool get degraded => _degraded;

  @override
  String? get warning =>
      _degraded ? 'المخزن الأساسي ما يجاوبش: نخدمو بالملف المحلّي' : null;

  @override
  DateTime? get lastSuccessAt =>
      primary.lastSuccessAt ?? fallback?.lastSuccessAt;

  @override
  DateTime? get lastErrorAt => primary.lastErrorAt;

  @override
  Future<String?> read() async {
    try {
      final value = await primary.read();
      _degraded = false;
      _fallbackReadAt = null;
      return value;
    } on Object {
      _degraded = true;
      final fb = fallback;
      if (fb == null) rethrow;
      final value = await fb.read();
      _fallbackReadAt = _stampOf(value) ?? DateTime.now();
      return value;
    }
  }

  @override
  Future<void> write(String payload) async {
    final stale = await _staleAgainstPrimary(payload);
    if (stale) {
      // الأساسي رجع وفيه صورة أحدث: ما نكتبوش فوقها صورة قديمة من الملف.
      _degraded = false;
      return;
    }
    try {
      await primary.write(payload);
      _degraded = false;
    } on Object {
      _degraded = true;
      final fb = fallback;
      if (fb == null) rethrow;
      await fb.write(payload);
    }
  }

  /// true كان الصورة جاية من البديل وفي نفس الوقت الأساسي فيه صورة
  /// أحدث منها. المقارنة بالتاريخ (`savedAt`) موش بالمحتوى: البديل
  /// ينجّم يكون فيه أحدث صورة، وساعتها الكتابة لازم تكمّل.
  Future<bool> _staleAgainstPrimary(String payload) async {
    if (fallback == null) return false;
    if (_fallbackReadAt == null) return false;
    final payloadAt = _stampOf(payload);
    if (payloadAt == null) return false;
    try {
      final remote = await primary.read();
      if (remote == null || remote.trim().isEmpty) return false;
      final remoteAt = _stampOf(remote);
      if (remoteAt == null) return false;
      return remoteAt.isAfter(payloadAt);
    } on Object {
      // الأساسي مازال طايح: نكتبو في البديل عادي.
      return false;
    }
  }

  /// تاريخ الحفظ من الصورة (`savedAt`)، ولا null كان الصورة قديمة/فاسدة.
  static DateTime? _stampOf(String? payload) {
    if (payload == null || payload.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return null;
      final raw = decoded['savedAt'];
      if (raw is num) return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
      if (raw is String) return DateTime.tryParse(raw);
    } on FormatException {
      return null;
    }
    return null;
  }

  @override
  Future<void> writeCorruptBackup(String payload) async {
    await primary.writeCorruptBackup(payload);
    await fallback?.writeCorruptBackup(payload);
  }

  @override
  Future<void> close() async {
    await primary.close();
    await fallback?.close();
  }
}

/// يختار المخزن من متغيّرات البيئة. `null` معناها الحفظ مسكّر بالحق.
StateStore? stateStoreFromEnv({Map<String, String>? environment}) {
  final env = environment ?? Platform.environment;
  final url = (env['QAADA_STATE_URL'] ?? '').trim();
  final token = (env['QAADA_STATE_TOKEN'] ?? '').trim();
  final rawFile = env['QAADA_STATE_FILE'] ?? 'data/loup_rooms.json';
  final fileValue = rawFile.trim();
  final fileOff = fileValue.isEmpty || fileValue.toLowerCase() == 'off';
  FileStateStore? fileStore({String? warning}) =>
      fileOff ? null : FileStateStore(File(fileValue), warning: warning);

  if (url.isNotEmpty && token.isNotEmpty) {
    final uri = Uri.tryParse(url);
    final localHttp = uri != null &&
        uri.scheme == 'http' &&
        (uri.host == '127.0.0.1' || uri.host == 'localhost');
    if (uri == null || (uri.scheme != 'https' && !localHttp)) {
      // ما نبعثوش التوكن على HTTP مكشوف لبرّا.
      return fileStore(
        warning: 'QAADA_STATE_URL لازم يكون https: الحفظ على الملف المحلّي',
      );
    }
    final key = (env['QAADA_STATE_KEY'] ?? '').trim();
    return FallbackStateStore(
      UpstashStateStore(
        url: url,
        token: token,
        key: key.isEmpty ? 'qaada:loup' : key,
      ),
      fileStore(),
    );
  }
  if (url.isNotEmpty || token.isNotEmpty) {
    return fileStore(
      warning: 'إعداد Upstash ناقص (لازم QAADA_STATE_URL و QAADA_STATE_TOKEN '
          'الزوز): الحفظ على الملف المحلّي',
    );
  }
  return fileStore();
}
