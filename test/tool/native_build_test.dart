import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../tool/src/cli.dart';
import '../../tool/src/native_build.dart';

void main() {
  group('BuildUiOptions.parse', () {
    test('defaults to Release without embedding', () {
      final options = BuildUiOptions.parse([]);
      expect([options.config, options.embed, options.cmakeArgs], ['Release', false, isEmpty]);
    });

    test('reads every option', () {
      final options = BuildUiOptions.parse(['--config', 'Debug', '--embed', '--', '-A', 'ARM64']);
      expect(
        [options.config, options.embed, options.cmakeArgs],
        [
          'Debug',
          true,
          ['-A', 'ARM64'],
        ],
      );
      expect(BuildUiOptions.parse(['--config=MinSizeRel']).config, 'MinSizeRel');
    });

    test('passes everything after -- through to cmake', () {
      expect(BuildUiOptions.parse(['--', '--embed']).cmakeArgs, ['--embed']);
      expect(BuildUiOptions.parse(['--embed', '--']).cmakeArgs, isEmpty);
    });

    test('rejects bad arguments', () {
      for (final args in [
        ['--config'],
        ['--config', 'Fast'],
        ['--config=release'],
        ['--verbose'],
      ]) {
        expect(() => BuildUiOptions.parse(args), throwsA(isA<UsageException>()), reason: '$args');
      }
    });
  });

  test('cmake commands configure then build the same folder', () {
    final commands = const BuildUiOptions(config: 'Debug', cmakeArgs: ['-A', 'x64']).cmakeCommands;
    expect(commands, [
      ['-S', 'native', '-B', 'build/native', '-DCMAKE_BUILD_TYPE=Debug', '-A', 'x64'],
      ['--build', 'build/native', '--config', 'Debug', '--parallel'],
    ]);
  });

  group('findUiLibrary', () {
    late Directory out;

    setUp(() => out = Directory.systemTemp.createTempSync('morpheus_out_'));
    tearDown(() => out.deleteSync(recursive: true));

    void touch(String name) => File(p.join(out.path, name)).writeAsStringSync('');

    test('finds the library for any platform', () {
      for (final name in ['morpheus_ui.dll', 'morpheus_ui.so', 'morpheus_ui.dylib']) {
        touch(name);
        expect(findUiLibrary(out.path), p.join(out.path, name));
        File(p.join(out.path, name)).deleteSync();
      }
    });

    test('ignores build by-products', () {
      for (final name in ['morpheus_ui.dll', 'morpheus_ui.lib', 'morpheus_ui.exp', 'morpheus_ui.pdb', 'morpheus_ui.dll.manifest']) {
        touch(name);
      }
      expect(findUiLibrary(out.path), p.join(out.path, 'morpheus_ui.dll'));
    });

    test('fails when the library is missing or ambiguous', () {
      expect(() => findUiLibrary(p.join(out.path, 'missing')), throwsA(isA<ToolException>()));
      expect(() => findUiLibrary(out.path), throwsA(isA<ToolException>()));
      touch('morpheus_ui.dll');
      touch('morpheus_ui.so');
      expect(() => findUiLibrary(out.path), throwsA(isA<ToolException>()));
    });
  });
}
