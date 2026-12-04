import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../core/errors.dart';

final class DownloadResult {
  const DownloadResult({required this.notModified, this.etag});

  final bool notModified;
  final String? etag;
}

Future<String> fetchString(Uri uri, {Duration? timeout}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = _get(client, uri).then((response) => response.transform(utf8.decoder).join());
    return await (timeout == null ? request : request.timeout(timeout));
  } finally {
    client.close(force: true);
  }
}

/// Downloads [uri] to [path] through `<path>.part`. With [expectedSha256]
/// (lowercase hex) the file is kept only if its SHA-256 matches; otherwise
/// nothing is left behind and an [UpdaterException] is thrown.
Future<DownloadResult> downloadFile(HttpClient client, Uri uri, String path, {String? ifNoneMatch, String? expectedSha256}) async {
  final response = await _get(client, uri, ifNoneMatch: ifNoneMatch);
  if (response.statusCode == HttpStatus.notModified) {
    await response.drain<void>();
    return const DownloadResult(notModified: true);
  }

  final partial = File('$path.part');
  final digest = _DigestSink();
  final hasher = sha256.startChunkedConversion(digest);
  final sink = partial.openWrite();
  try {
    await sink.addStream(
      response.map((chunk) {
        hasher.add(chunk);
        return chunk;
      }),
    );
    await sink.close();
    hasher.close();
    final actual = digest.value.toString();
    if (expectedSha256 != null && actual != expectedSha256) {
      throw UpdaterException('SHA-256 mismatch: expected $expectedSha256, got $actual');
    }
  } catch (_) {
    await sink.close().catchError((_) {});
    if (await partial.exists()) await partial.delete();
    rethrow;
  }

  await partial.rename(path);
  return DownloadResult(notModified: false, etag: response.headers.value(HttpHeaders.etagHeader));
}

final class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}

Future<HttpClientResponse> _get(HttpClient client, Uri uri, {String? ifNoneMatch}) async {
  final request = await client.getUrl(uri);
  if (ifNoneMatch != null) request.headers.set(HttpHeaders.ifNoneMatchHeader, ifNoneMatch);
  final response = await request.close();
  final ok = (response.statusCode >= 200 && response.statusCode < 300) || (ifNoneMatch != null && response.statusCode == HttpStatus.notModified);
  if (!ok) {
    await response.drain<void>();
    throw UpdaterException('HTTP error: ${response.statusCode} ${response.reasonPhrase}');
  }
  return response;
}
