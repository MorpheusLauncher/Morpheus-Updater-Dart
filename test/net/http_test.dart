import 'dart:io';

import 'package:morpheus_updater/src/core/errors.dart';
import 'package:morpheus_updater/src/net/http.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late HttpServer server;
  late Directory temp;
  late HttpClient client;

  Uri url(String path) => Uri.parse('http://${server.address.host}:${server.port}$path');

  setUp(() async {
    temp = Directory.systemTemp.createTempSync('morpheus_http_');
    client = HttpClient();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final response = request.response;
      switch (request.uri.path) {
        case '/file':
          if (request.headers.value(HttpHeaders.ifNoneMatchHeader) == '"v1"') {
            response.statusCode = HttpStatus.notModified;
          } else {
            response.headers.set(HttpHeaders.etagHeader, '"v1"');
            response.write('payload');
          }
        case '/text':
          response.write('héllo');
        case '/slow':
          await Future<void>.delayed(const Duration(seconds: 2));
          response.write('late');
        case '/not-modified':
          response.statusCode = HttpStatus.notModified;
        default:
          response.statusCode = HttpStatus.notFound;
      }
      await response.close();
    });
  });

  tearDown(() async {
    client.close(force: true);
    await server.close(force: true);
    temp.deleteSync(recursive: true);
  });

  group('downloadFile', () {
    test('saves the body and returns the etag', () async {
      final path = p.join(temp.path, 'file.zip');
      final result = await downloadFile(client, url('/file'), path);
      expect((result.notModified, result.etag), (false, '"v1"'));
      expect(File(path).readAsStringSync(), 'payload');
      expect(File('$path.part').existsSync(), isFalse);
    });

    test('a matching etag leaves the file untouched', () async {
      final path = p.join(temp.path, 'file.zip');
      final result = await downloadFile(client, url('/file'), path, ifNoneMatch: '"v1"');
      expect(result.notModified, isTrue);
      expect(File(path).existsSync(), isFalse);
    });

    test('304 without If-None-Match is an error', () async {
      expect(downloadFile(client, url('/not-modified'), p.join(temp.path, 'x')), throwsA(isA<UpdaterException>()));
    });

    test('keeps the file when the SHA-256 matches', () async {
      final path = p.join(temp.path, 'file.zip');
      // sha256('payload')
      const hash = '239f59ed55e737c77147cf55ad0c1b030b6d7ee748a7426952f9b852d5a935e5';
      await downloadFile(client, url('/file'), path, expectedSha256: hash);
      expect(File(path).readAsStringSync(), 'payload');
    });

    test('a SHA-256 mismatch throws and leaves nothing behind', () async {
      final path = p.join(temp.path, 'file.zip');
      File(path).writeAsStringSync('previous');
      await expectLater(
        downloadFile(client, url('/file'), path, expectedSha256: '0' * 64),
        throwsA(isA<UpdaterException>().having((e) => e.message, 'message', contains('SHA-256'))),
      );
      expect(File(path).readAsStringSync(), 'previous', reason: 'the old file stays');
      expect(File('$path.part').existsSync(), isFalse);
    });

    test('HTTP errors throw and leave nothing behind', () async {
      final path = p.join(temp.path, 'missing.zip');
      await expectLater(downloadFile(client, url('/missing'), path), throwsA(isA<UpdaterException>().having((e) => e.message, 'message', contains('404'))));
      expect(temp.listSync(), isEmpty);
    });
  });

  group('fetchString', () {
    test('decodes UTF-8', () async {
      expect(await fetchString(url('/text')), 'héllo');
    });

    test('honours the timeout', () async {
      expect(fetchString(url('/slow'), timeout: const Duration(milliseconds: 200)), throwsA(anything));
    });
  });
}
