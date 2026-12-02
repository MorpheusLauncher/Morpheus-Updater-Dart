import 'dart:io';

import 'package:path/path.dart' as p;

/// Wrong command line: the tool prints the message and its usage, exit code 64.
final class UsageException implements Exception {
  const UsageException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Expected failure (missing file, failed command): message only, exit code 1.
final class ToolException implements Exception {
  const ToolException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Runs a tool body and maps [UsageException]/[ToolException] to exit codes.
/// Anything else propagates with its stack trace, since it is a bug.
Future<void> runTool(String usage, List<String> args, Future<void> Function() body) async {
  if (args.contains('-h') || args.contains('--help')) {
    stdout.writeln(usage);
    return;
  }
  try {
    await body();
  } on UsageException catch (e) {
    stderr
      ..writeln('Error: ${e.message}')
      ..writeln()
      ..writeln(usage);
    exitCode = 64;
  } on ToolException catch (e) {
    stderr.writeln('Error: ${e.message}');
    exitCode = 1;
  }
}

/// The package root (folder with `pubspec.yaml` declaring `morpheus_updater`),
/// searched upwards from [start] so the tools work from any subfolder.
String findProjectRoot([String? start]) {
  var dir = p.absolute(start ?? Directory.current.path);
  while (true) {
    final pubspec = File(p.join(dir, 'pubspec.yaml'));
    if (pubspec.existsSync() && pubspec.readAsLinesSync().any((line) => line.trim() == 'name: morpheus_updater')) return dir;
    final parent = p.dirname(dir);
    if (parent == dir) throw const ToolException('Run this tool from inside the morpheus_updater project');
    dir = parent;
  }
}
