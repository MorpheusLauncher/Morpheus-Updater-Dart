import 'dart:io';

import 'package:path/path.dart' as p;

import '../logging/updater_log.dart';
import 'libraries.dart';

const _prefix = 'libjsoncpp.so.';
const _compatVersions = ['24', '25', '26'];

typedef JsoncppLibrary = ({String path, String version});

Future<void> ensureJsoncppSymlinks(UpdaterLog log) async {
  log('Searching for libjsoncpp for compatibility symlinks...');

  final cache = await ldconfigOutput();
  if (cache == null) log('Could not run ldconfig to find libraries.');

  final installed = <JsoncppLibrary>[];
  for (final line in jsoncppLines(cache ?? '')) {
    log('ldconfig match: ${line.trim()}');
    final library = parseJsoncppLine(line);
    if (library != null && File(library.path).existsSync()) installed.add(library);
  }

  final newest = newestJsoncpp(installed);
  if (newest == null) {
    log('No libjsoncpp version found via ldconfig.');
    return;
  }

  final dir = p.dirname(newest.path);
  log('Using $_prefix${newest.version} from $dir for symlinks');

  for (final version in _compatVersions) {
    if (_sameMajor(newest.version, version)) continue;

    final link = p.join(dir, '$_prefix$version');
    if (FileSystemEntity.typeSync(link) != FileSystemEntityType.notFound) {
      log('Symlink or file $_prefix$version already exists.');
      continue;
    }
    await _createSymlink(link, version, newest.version, log);
  }
}

Iterable<String> jsoncppLines(String ldconfigCache) => ldconfigCache.split('\n').where((line) => line.contains(_prefix));

JsoncppLibrary? parseJsoncppLine(String line) {
  final arrow = line.lastIndexOf('=> ');
  if (arrow < 0) return null;
  final path = line.substring(arrow + 3).trim();
  final name = p.basename(path);
  return name.startsWith(_prefix) ? (path: path, version: name.substring(_prefix.length)) : null;
}

JsoncppLibrary? newestJsoncpp(Iterable<JsoncppLibrary> libraries) =>
    libraries.fold<JsoncppLibrary?>(null, (newest, lib) => newest == null || _compareVersions(lib.version, newest.version) > 0 ? lib : newest);

bool _sameMajor(String version, String major) => version == major || version.startsWith('$major.');

int _compareVersions(String a, String b) {
  final left = a.split('.').map(int.tryParse).toList();
  final right = b.split('.').map(int.tryParse).toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    final diff = (left[i] ?? 0).compareTo(right[i] ?? 0);
    if (diff != 0) return diff;
  }
  return left.length.compareTo(right.length);
}

Future<void> _createSymlink(String link, String version, String targetVersion, UpdaterLog log) async {
  log('Creating compatibility symlink $_prefix$version -> $_prefix$targetVersion');
  try {
    final result = await Process.run('pkexec', ['ln', '-s', '$_prefix$targetVersion', link]);
    log(result.exitCode == 0 ? 'Successfully created symlink $_prefix$version' : 'Failed to create symlink $_prefix$version (exit code: ${result.exitCode})');
  } on ProcessException catch (e) {
    log('Error running pkexec for symlink: $e');
  }
}
