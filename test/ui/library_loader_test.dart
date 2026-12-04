import 'dart:io';

import 'package:morpheus_updater/src/core/host.dart';
import 'package:morpheus_updater/src/ui/native/library_loader.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test('extracted name carries the id and the platform extension', () {
    expect(extractedLibraryName(HostOs.windows, 'abc'), 'morpheus_ui-abc.dll');
    expect(extractedLibraryName(HostOs.linux, 'abc'), 'morpheus_ui-abc.so');
    expect(extractedLibraryName(HostOs.macos, 'abc'), 'morpheus_ui-abc'); // the helper executable
  });

  group('resolveDevLibrary', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('morpheus_ui_'));
    tearDown(() => temp.deleteSync(recursive: true));

    test('a folder resolves to the library inside it', () {
      expect(resolveDevLibrary(temp.path, HostOs.windows), p.join(temp.path, 'morpheus_ui.dll'));
      expect(resolveDevLibrary(temp.path, HostOs.linux), p.join(temp.path, 'morpheus_ui.so'));
      expect(resolveDevLibrary(temp.path, HostOs.macos), p.join(temp.path, 'morpheus_ui'));
    });

    test('a file path is used as is', () {
      final file = p.join(temp.path, 'custom.dll');
      expect(resolveDevLibrary(file, HostOs.windows), file);
    });
  });
}
