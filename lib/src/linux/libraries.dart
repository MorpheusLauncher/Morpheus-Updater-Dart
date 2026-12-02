import 'dart:io';

import 'package:path/path.dart' as p;

const _ldconfigCandidates = ['ldconfig', '/sbin/ldconfig', '/usr/sbin/ldconfig', '/usr/bin/ldconfig'];
const _libraryDirs = ['/usr/lib', '/usr/lib64', '/lib', '/lib64'];

Future<String?> ldconfigOutput() async {
  for (final command in _ldconfigCandidates) {
    try {
      final result = await Process.run(command, ['-p']);
      if (result.exitCode == 0) return result.stdout as String;
    } on ProcessException catch (_) {}
  }
  return null;
}

Future<bool> isLibraryPresent(String name, {String? ldconfigCache}) async {
  if (ldconfigCache != null) return ldconfigCache.contains(name);

  for (final dir in _libraryDirs) {
    try {
      await for (final entry in Directory(dir).list()) {
        if (p.basename(entry.path).contains(name)) return true;
      }
    } on FileSystemException catch (_) {}
  }
  return false;
}
