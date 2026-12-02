import 'dart:io';

import 'package:path/path.dart' as p;

import 'src/cli.dart';
import 'src/embed.dart';
import 'src/native_build.dart';

final _usage =
    '''
Builds the native ImGui library (native/) into build/native/out.

Usage: dart run tool/build_ui.dart [--config <name>] [--embed] [-- <cmake args>]

  --config <name>   ${buildConfigs.join(' | ')} (default: Release)
  --embed           also embed the library into lib/src/generated (release
                    builds only: do not commit the result)
  -- <cmake args>   extra arguments for the cmake configure step, e.g. -A ARM64''';

Future<void> main(List<String> args) => runTool(_usage, args, () async {
  final options = BuildUiOptions.parse(args);
  final root = findProjectRoot();

  for (final command in options.cmakeCommands) {
    await _cmake(command, root);
  }

  final library = findUiLibrary(p.join(root, nativeOutDir));
  stdout.writeln('UI library ready: ${p.relative(library, from: root)}');

  if (options.embed) {
    final result = embedAssets(root, uiLibraryPath: library);
    stdout.writeln('Embedded into $uiLibraryOutput (${result.uiLibraryBytes} bytes)');
  }
});

Future<void> _cmake(List<String> args, String root) async {
  final Process process;
  try {
    process = await Process.start('cmake', args, workingDirectory: root, mode: ProcessStartMode.inheritStdio);
  } on ProcessException {
    throw const ToolException('cmake not found in PATH');
  }
  final code = await process.exitCode;
  if (code != 0) throw ToolException('cmake ${args.join(' ')} failed with exit code $code');
}
