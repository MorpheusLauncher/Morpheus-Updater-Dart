import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../tool/src/cli.dart';
import '../../tool/src/embed.dart';

void main() {
  group('parseEmbedArgs', () {
    test('accepts no arguments', () => expect(parseEmbedArgs([]), isNull));

    test('accepts both --ui-library forms', () {
      expect(parseEmbedArgs(['--ui-library', 'out/x.dll']), 'out/x.dll');
      expect(parseEmbedArgs(['--ui-library=out/x.dll']), 'out/x.dll');
    });

    test('rejects anything else', () {
      for (final args in [
        ['--ui-library'],
        ['--ui-library='],
        ['--ui-library', ''],
        ['x.dll'],
        ['--ui-library', 'a', 'b'],
      ]) {
        expect(() => parseEmbedArgs(args), throwsA(isA<UsageException>()), reason: '$args');
      }
    });
  });

  group('fnv1a32', () {
    test('matches the reference vectors', () {
      expect(fnv1a32([]), 0x811C9DC5);
      expect(fnv1a32(ascii.encode('a')), 0xE40C292C);
      expect(fnv1a32(ascii.encode('foobar')), 0xBF9CF968);
    });

    test('libraryId is 8 lowercase hex digits', () {
      expect(libraryId([]), '811c9dc5');
      expect(libraryId([1, 2, 3]), matches(RegExp(r'^[0-9a-f]{8}$')));
    });
  });

  group('rendered sources', () {
    test('icon round-trips through base64', () {
      final source = renderIconSource([0, 1, 2, 255]);
      expect(source, startsWith('// GENERATED'));
      expect(base64Decode(RegExp(r"'([^']*)'").firstMatch(source)!.group(1)!), [0, 1, 2, 255]);
    });

    test('no UI library renders the null stub', () {
      final source = renderUiLibrarySource(null);
      expect(source, contains('const String? uiLibraryBase64 = null;'));
      expect(source, contains("const String uiLibraryId = '';"));
    });

    test('UI library renders bytes and id', () {
      final source = renderUiLibrarySource([9, 8, 7]);
      expect(source, contains("'${base64Encode([9, 8, 7])}'"));
      expect(source, contains("uiLibraryId = '${libraryId([9, 8, 7])}'"));
    });

    test('the committed stub matches the generator', () {
      final committed = File(p.join(findProjectRoot(), uiLibraryOutput)).readAsStringSync().replaceAll('\r\n', '\n');
      expect(committed, renderUiLibrarySource(null), reason: 'run: dart run tool/embed_assets.dart');
    });

    test('the committed icon matches assets/morpheus.ico', () {
      final root = findProjectRoot();
      final committed = File(p.join(root, iconOutput)).readAsStringSync().replaceAll('\r\n', '\n');
      expect(committed, renderIconSource(File(p.join(root, iconAsset)).readAsBytesSync()), reason: 'run: dart run tool/embed_assets.dart');
    });
  });

  group('embedAssets', () {
    late Directory root;

    setUp(() {
      root = Directory.systemTemp.createTempSync('morpheus_embed_');
      File(p.join(root.path, iconAsset))
        ..createSync(recursive: true)
        ..writeAsBytesSync([1, 2, 3, 4]);
    });
    tearDown(() => root.deleteSync(recursive: true));

    String generated(String path) => File(p.join(root.path, path)).readAsStringSync();

    test('writes the icon and the stub', () {
      expect(embedAssets(root.path), (iconBytes: 4, uiLibraryBytes: null));
      expect(generated(iconOutput), renderIconSource([1, 2, 3, 4]));
      expect(generated(uiLibraryOutput), renderUiLibrarySource(null));
    });

    test('embeds a UI library', () {
      final library = File(p.join(root.path, 'morpheus_ui.dll'))..writeAsBytesSync([5, 6]);
      expect(embedAssets(root.path, uiLibraryPath: library.path), (iconBytes: 4, uiLibraryBytes: 2));
      expect(generated(uiLibraryOutput), renderUiLibrarySource([5, 6]));
    });

    test('fails on missing inputs without writing anything', () {
      expect(() => embedAssets(root.path, uiLibraryPath: p.join(root.path, 'missing.dll')), throwsA(isA<ToolException>()));
      expect(Directory(p.join(root.path, generatedDir)).existsSync(), isFalse);

      File(p.join(root.path, iconAsset)).deleteSync();
      expect(() => embedAssets(root.path), throwsA(isA<ToolException>()));
    });
  });
}
