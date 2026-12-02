import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/packages.dart';
import '../host/host.dart';

final class Installation {
  const Installation(this.dir, this.host);

  factory Installation.forHost(Host host) => Installation(_defaultDir(host), host);

  final String dir;
  final Host host;

  String path(String name) => p.join(dir, name);

  String get appPath => path(host.launcherApp);

  /// What self-update installs and replaces: the `.app` bundle on macOS, the
  /// executable elsewhere.
  String get updaterInstallPath => path(host.updaterBundle ?? host.updaterExe);

  /// The updater executable to run.
  String get updaterPath => host.updaterBundle == null ? updaterInstallPath : p.join(updaterInstallPath, 'Contents', 'MacOS', host.updaterExe);

  bool get hasApp => FileSystemEntity.typeSync(appPath) != FileSystemEntityType.notFound;

  bool get hasLauncherJars => launcherJars.every((jar) => File(path(jar)).existsSync());

  File get _versionFile => File(path('version.txt'));

  Future<void> create() => Directory(dir).create(recursive: true);

  Future<String?> readVersion() async {
    try {
      final lines = await _versionFile.readAsLines();
      final version = lines.isEmpty ? '' : lines.first.trim();
      return version.isEmpty ? null : version;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> writeVersion(String version) => _versionFile.writeAsString(version);

  static String _defaultDir(Host host) => switch (host.os) {
    HostOs.windows => p.join(_nonEmpty(Platform.environment['APPDATA']) ?? host.homeDir, '.morpheus'),
    HostOs.macos => p.join(host.homeDir, 'Library', 'Application Support', 'morpheus'),
    HostOs.linux => p.join(host.homeDir, '.morpheus'),
  };

  static String? _nonEmpty(String? value) => value == null || value.isEmpty ? null : value;
}
