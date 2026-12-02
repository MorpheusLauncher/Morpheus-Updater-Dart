import 'build_config.dart';

abstract final class Endpoints {
  static const String host = 'morpheuslauncher.it';
  static final Uri versions = Uri.https(host, '/api/versions');

  /// Launcher packages and jars: `/downloads/launcher/<channel>/<file>`.
  static Uri launcherFile(ReleaseChannel channel, String file) => _downloads(['launcher', channel.key, file]);

  /// Updater binaries linked by the website: `/downloads/updater/<channel>/<file>`.
  static Uri updaterFile(ReleaseChannel channel, String file) => _downloads(['updater', channel.key, file]);

  // pathSegments percent-encodes any reserved characters in file names.
  static Uri _downloads(List<String> segments) => Uri(scheme: 'https', host: host, pathSegments: ['downloads', ...segments]);
}
