import 'dart:convert';

import '../core/build_config.dart';
import '../core/errors.dart';
import 'endpoints.dart';
import 'http.dart';

final class RemoteFile {
  const RemoteFile(this.url, this.sha256);

  final Uri url;

  /// Lowercase hex SHA-256 the downloaded file must match.
  final String sha256;
}

/// What the server publishes for one channel: the updater for each platform
/// (`windows-x64`, `linux-arm64`, `macos`, …, see [updaterPlatform]) and the
/// launcher files by name (`Launcher.jar`, `morpheus_win_x64.zip`, …).
final class ReleaseCatalog {
  const ReleaseCatalog({required this.updater, required this.launcher});

  final Map<String, RemoteFile> updater;
  final Map<String, RemoteFile> launcher;

  RemoteFile launcherFile(String name) => launcher[name] ?? (throw UpdaterException('$name is not published on the server'));
}

Future<ReleaseCatalog> fetchReleaseCatalog(ReleaseChannel channel, {Duration? timeout}) async =>
    parseReleaseCatalog(await fetchString(Endpoints.hashes, timeout: timeout), channel);

final _sha256 = RegExp(r'^[0-9a-f]{64}$');

/// Reads `{"<channel>": {"updater": {"<platform>": {url, sha256}}, "launcher": {"<file>": {url, sha256}}}}`.
/// Entries with a URL to another server or a malformed hash are dropped, so
/// they count as not published.
ReleaseCatalog parseReleaseCatalog(String body, ReleaseChannel channel) {
  final Object? json;
  try {
    json = jsonDecode(body);
  } on FormatException {
    throw const UpdaterException('error decoding response body');
  }
  final section = json is Map ? json[channel.key] : null;
  if (section is! Map) throw UpdaterException("Missing '${channel.key}' files in server response");
  return ReleaseCatalog(updater: _files(section['updater']), launcher: _files(section['launcher']));
}

Map<String, RemoteFile> _files(Object? json) {
  if (json is! Map) return const {};
  return {
    for (final MapEntry(:key, :value) in json.entries)
      // Not `key: ?_file(value)`: the Windows 7 build compiles with Dart 3.3.
      if (key is String && value is Map)
        if (_file(value) case final file?) key: file,
  };
}

RemoteFile? _file(Map json) {
  final (url, sha256) = (json['url'], json['sha256']);
  if (url is! String || sha256 is! String) return null;
  final hash = sha256.toLowerCase();
  final resolved = Endpoints.resolve(url);
  return resolved != null && _sha256.hasMatch(hash) ? RemoteFile(resolved, hash) : null;
}
