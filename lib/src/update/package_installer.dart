import 'dart:io';

import 'package:archive/archive_io.dart';

import '../core/installation.dart';
import '../core/packages.dart';
import '../core/updater_log.dart';
import '../platforms/macos/dmg.dart';

Future<bool> installGuiPackage(Installation installation, GuiPackage package, UpdaterLog log) async {
  final path = installation.path(package.file);

  log('Extracting: ${package.file}');
  try {
    await switch (package.format) {
      PackageFormat.zip => extractFileToDisk(path, installation.dir, verify: true),
      PackageFormat.dmg => installFromDmg(installation, path),
    };
  } catch (e) {
    log('Extraction error: ${package.file} -> $e');
    return false;
  }
  log('Extracted: ${package.file}');

  try {
    await File(path).delete();
    log('Removed: ${package.file}');
  } on FileSystemException catch (e) {
    log('Error removing ${package.format.name}: $e');
  }
  return true;
}
