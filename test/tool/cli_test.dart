import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../tool/src/cli.dart';

void main() {
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('morpheus_cli_'));
  tearDown(() => temp.deleteSync(recursive: true));

  group('findProjectRoot', () {
    test('finds the root from a nested folder', () {
      File(p.join(temp.path, 'pubspec.yaml')).writeAsStringSync('name: morpheus_updater\n');
      final nested = Directory(p.join(temp.path, 'a', 'b'))..createSync(recursive: true);
      expect(findProjectRoot(nested.path), p.absolute(temp.path));
    });

    test('skips pubspecs of other packages', () {
      File(p.join(temp.path, 'pubspec.yaml')).writeAsStringSync('name: morpheus_updater\n');
      final other = Directory(p.join(temp.path, 'other'))..createSync();
      File(p.join(other.path, 'pubspec.yaml')).writeAsStringSync('name: something_else\n');
      expect(findProjectRoot(other.path), p.absolute(temp.path));
    });

    test('fails outside the project', () {
      expect(() => findProjectRoot(temp.path), throwsA(isA<ToolException>()));
    });

    test('finds this repository from the current directory', () {
      expect(File(p.join(findProjectRoot(), 'tool', 'embed_assets.dart')).existsSync(), isTrue);
    });
  });
}
