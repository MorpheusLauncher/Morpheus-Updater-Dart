import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/host.dart';
import '../../core/installation.dart';
import '../../generated/ui_library.g.dart';

const _baseName = 'morpheus_ui';

/// Development override: path to a locally built library (or to the folder that
/// contains it, e.g. `build/native/out`). Used by the IntelliJ run configuration.
const devLibraryEnv = 'MORPHEUS_UI_LIBRARY';

/// Extracts the embedded `morpheus_ui` library (see `ui_library.g.dart`) into
/// `<install>/lib` and opens it. Returns null when no library is embedded for
/// this build or it cannot be loaded, in which case the updater runs headless.
///
/// When [devLibraryEnv] is set, that library is opened instead.
Future<DynamicLibrary?> loadUiLibrary(Installation installation) async {
  final path = await uiLibraryPath(installation);
  if (path == null) return null;
  try {
    return DynamicLibrary.open(path);
  } on Object catch (e) {
    stderr.writeln('Cannot load the UI library ($path), falling back to the console: $e');
    return null;
  }
}

/// Path of the native UI: the [devLibraryEnv] override, or the embedded copy
/// extracted into `<install>/lib`. On macOS it is the helper executable (see
/// `platforms/macos/process_window.dart`), elsewhere a library for [DynamicLibrary.open].
/// Returns null when there is none.
Future<String?> uiLibraryPath(Installation installation) async {
  final os = installation.host.os;
  final devPath = Platform.environment[devLibraryEnv];
  if (devPath != null && devPath.isNotEmpty) return p.absolute(resolveDevLibrary(devPath, os));

  final encoded = uiLibraryBase64;
  if (encoded == null) return null;

  try {
    final dir = Directory(installation.path('lib'));
    final file = File(p.join(dir.path, extractedLibraryName(os, uiLibraryId)));
    if (!await file.exists()) {
      await dir.create(recursive: true);
      await file.writeAsBytes(base64Decode(encoded), flush: true);
    }
    if (os == HostOs.macos) await _makeExecutable(file.path);
    await _deleteStaleCopies(dir, keep: file);
    return file.path;
  } on Object catch (e) {
    stderr.writeln('Cannot extract the UI library, falling back to the console: $e');
    return null;
  }
}

/// Name of the extracted copy; [id] is a content hash, so an update never reuses it.
String extractedLibraryName(HostOs os, String id) => '$_baseName-$id${_extension(os)}';

/// [path] as given in [devLibraryEnv]: the library itself, or the folder holding it.
String resolveDevLibrary(String path, HostOs os) => FileSystemEntity.isDirectorySync(path) ? p.join(path, '$_baseName${_extension(os)}') : path;

Future<void> _makeExecutable(String path) async {
  final result = await Process.run('chmod', ['755', path]);
  if (result.exitCode != 0) throw FileSystemException('chmod failed: ${result.stderr}', path);
}

String _extension(HostOs os) => switch (os) {
  HostOs.windows => '.dll',
  HostOs.macos => '', // the helper executable
  HostOs.linux => '.so',
};

Future<void> _deleteStaleCopies(Directory dir, {required File keep}) async {
  await for (final entry in dir.list()) {
    if (entry is File && p.basename(entry.path).startsWith('$_baseName-') && !p.equals(entry.path, keep.path)) {
      await entry.delete().then((_) {}, onError: (Object _) {});
    }
  }
}
