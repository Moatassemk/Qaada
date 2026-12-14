// بديل Upstash للتجربة المحلية برك: GET /get/:key و POST /set/:key
// مع `Authorization: Bearer secret`. كل شيء في الذاكرة.
//
//   PORT=8093 TOKEN=secret dart run bin/fake_upstash.dart
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8093;
  final token = Platform.environment['TOKEN'] ?? 'secret';
  final data = <String, String>{};
  final server = await HttpServer.bind('127.0.0.1', port);
  stdout.writeln('fake upstash على 127.0.0.1:$port');
  await for (final request in server) {
    final auth = request.headers.value(HttpHeaders.authorizationHeader);
    if (auth != 'Bearer $token') {
      request.response.statusCode = HttpStatus.unauthorized;
      await request.response.close();
      continue;
    }
    final segments = request.uri.pathSegments;
    request.response.headers.contentType = ContentType.json;
    if (request.method == 'POST' &&
        segments.length == 2 &&
        segments[0] == 'set') {
      data[segments[1]] = await utf8.decoder.bind(request).join();
      request.response.write(jsonEncode({'result': 'OK'}));
    } else if (request.method == 'GET' &&
        segments.length == 2 &&
        segments[0] == 'get') {
      request.response.write(jsonEncode({'result': data[segments[1]]}));
    } else {
      request.response.statusCode = HttpStatus.notFound;
    }
    await request.response.close();
  }
}
