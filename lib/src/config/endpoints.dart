import 'build_config.dart';

abstract final class Endpoints {
  static const String host = 'morpheuslauncher.it';
  static const String _serverOverride = String.fromEnvironment('MORPHEUS_SERVER');
  static final Uri _base = _serverOverride.isEmpty ? Uri(scheme: 'https', host: host) : Uri.parse(_serverOverride);
  static final Uri versions = _base.replace(pathSegments: ['api', 'versions']);

  /// Launcher packages and jars: `/downloads/launcher/<channel>/<file>`.
  static Uri launcherFile(ReleaseChannel channel, String file) => _downloads(['launcher', channel.key, file]);

  /// Updater binaries linked by the website: `/downloads/updater/<channel>/<file>`.
  static Uri updaterFile(ReleaseChannel channel, String file) => _downloads(['updater', channel.key, file]);

  // pathSegments percent-encodes any reserved characters in file names.
  static Uri _downloads(List<String> segments) => _base.replace(pathSegments: ['downloads', ...segments]);
}
