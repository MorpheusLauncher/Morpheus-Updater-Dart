@Tags(['process'])
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../tool/src/pe.dart';
import 'pe_test.dart' show fakeExe;

/// Runs the real tool entry points, to check argument handling and exit codes.
Future<ProcessResult> runTool(String name, List<String> args) => Process.run(Platform.resolvedExecutable, ['run', 'tool/$name.dart', ...args]);

void main() {
  for (final tool in ['embed_assets', 'build_ui', 'windows_gui_subsystem']) {
    test('$tool --help prints usage', () async {
      final result = await runTool(tool, ['--help']);
      expect(result.exitCode, 0);
      expect(result.stdout, contains('Usage: dart run tool/$tool.dart'));
    });
  }

  test('bad arguments exit with 64 and print usage', () async {
    final result = await runTool('build_ui', ['--config', 'Fast']);
    expect(result.exitCode, 64);
    expect(result.stderr, allOf(contains('Unknown config'), contains('Usage:')));
  });

  group('windows_gui_subsystem', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('morpheus_pe_'));
    tearDown(() => temp.deleteSync(recursive: true));

    test('patches an executable and is idempotent', () async {
      final exe = File(p.join(temp.path, 'app.exe'))..writeAsBytesSync(fakeExe());

      final first = await runTool('windows_gui_subsystem', [exe.path]);
      expect(first.exitCode, 0, reason: '${first.stderr}');
      expect(readSubsystem(exe.readAsBytesSync()), guiSubsystem);

      final second = await runTool('windows_gui_subsystem', [exe.path]);
      expect(second.stdout, contains('already'));
    });

    test('fails on a missing or invalid file', () async {
      expect((await runTool('windows_gui_subsystem', [p.join(temp.path, 'missing.exe')])).exitCode, 1);

      final text = File(p.join(temp.path, 'readme.txt'))..writeAsStringSync('hello');
      final result = await runTool('windows_gui_subsystem', [text.path]);
      expect(result.exitCode, 1);
      expect(result.stderr, contains('Not a PE executable'));
    });
  });
}
