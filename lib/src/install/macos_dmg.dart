import 'dart:io';

import 'package:path/path.dart' as p;

import '../errors.dart';
import 'installation.dart';

Future<void> installFromDmg(Installation installation, String dmgPath) async {
  final mountPoint = await _attach(dmgPath);
  try {
    final app = Directory(installation.appPath);
    if (await app.exists()) await app.delete(recursive: true);

    final ditto = await Process.run('ditto', [p.join(mountPoint, installation.host.launcherApp), app.path]);
    if (ditto.exitCode != 0) throw UpdaterException('ditto failed: ${ditto.stderr}');

    await Process.run('xattr', ['-rd', 'com.apple.quarantine', app.path]);
  } finally {
    await Process.run('hdiutil', ['detach', mountPoint, '-force']);
  }
}

Future<String> _attach(String dmgPath) async {
  final result = await Process.run('hdiutil', ['attach', '-nobrowse', dmgPath]);
  final mountPoint = parseMountPoint(result.stdout as String);
  if (result.exitCode != 0 || mountPoint == null) throw const UpdaterException('Error while mounting DMG.');
  return mountPoint;
}

/// Last `/Volumes/...` mount point in `hdiutil attach` output (tab separated).
String? parseMountPoint(String hdiutilOutput) => hdiutilOutput.split('\n').where((line) => line.contains('/Volumes/')).map((line) => line.split('\t').last.trim()).lastOrNull;
