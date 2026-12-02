import 'dart:io';

import 'package:path/path.dart' as p;

import '../errors.dart';
import 'installation.dart';

Future<void> installFromDmg(Installation installation, String dmgPath) => copyAppFromDmg(dmgPath, installation.appPath, appName: installation.host.launcherApp);

/// Mounts [dmgPath] and copies the `.app` bundle named [appName] (the first
/// one found when null) to [destination], replacing whatever is there.
Future<void> copyAppFromDmg(String dmgPath, String destination, {String? appName}) async {
  final mountPoint = await _attach(dmgPath);
  try {
    final source = appName == null ? await _findApp(mountPoint) : p.join(mountPoint, appName);

    final target = Directory(destination);
    if (await target.exists()) await target.delete(recursive: true);

    final ditto = await Process.run('ditto', [source, target.path]);
    if (ditto.exitCode != 0) throw UpdaterException('ditto failed: ${ditto.stderr}');

    await Process.run('xattr', ['-rd', 'com.apple.quarantine', target.path]);
  } finally {
    await Process.run('hdiutil', ['detach', mountPoint, '-force']);
  }
}

Future<String> _findApp(String mountPoint) async {
  await for (final entity in Directory(mountPoint).list()) {
    if (entity is Directory && entity.path.endsWith('.app')) return entity.path;
  }
  throw const UpdaterException('No .app found in DMG.');
}

Future<String> _attach(String dmgPath) async {
  final result = await Process.run('hdiutil', ['attach', '-nobrowse', dmgPath]);
  final mountPoint = parseMountPoint(result.stdout as String);
  if (result.exitCode != 0 || mountPoint == null) throw const UpdaterException('Error while mounting DMG.');
  return mountPoint;
}

/// Last `/Volumes/...` mount point in `hdiutil attach` output (tab separated).
String? parseMountPoint(String hdiutilOutput) => hdiutilOutput.split('\n').where((line) => line.contains('/Volumes/')).map((line) => line.split('\t').last.trim()).lastOrNull;
