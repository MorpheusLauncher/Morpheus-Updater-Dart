import 'dart:io';

import 'package:morpheus_updater/src/core/host.dart';
import 'package:morpheus_updater/src/core/installation.dart';
import 'package:morpheus_updater/src/update/shortcut.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late Installation installation;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('morpheus_shortcut_');
    // macOS has no shortcut, so nothing is written outside [dir].
    installation = Installation(dir.path, const Host(HostOs.macos, HostArch.arm64));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  File marker() => File(installation.path(shortcutMarker));

  test('waits for the updater to be installed', () async {
    await createShortcut(installation);
    expect(marker().existsSync(), isFalse);
  });

  test('marks the shortcut as created', () async {
    File(installation.updaterPath).writeAsStringSync('');
    await createShortcut(installation);
    expect(marker().existsSync(), isTrue);
  });

  test('does not create it again once marked', () async {
    // Would write the icon and run PowerShell if the marker were ignored.
    final windows = Installation(dir.path, const Host(HostOs.windows, HostArch.x64));
    File(windows.updaterPath).writeAsStringSync('');
    marker().writeAsStringSync('');
    await createShortcut(windows);
    expect(File(windows.path('morpheus.ico')).existsSync(), isFalse);
  });
}
