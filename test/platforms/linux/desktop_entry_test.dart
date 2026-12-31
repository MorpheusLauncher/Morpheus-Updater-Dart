import 'dart:io';

import 'package:morpheus_updater/src/core/host.dart';
import 'package:morpheus_updater/src/core/installation.dart';
import 'package:morpheus_updater/src/platforms/linux/desktop_entry.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  // Paths are joined with the separator of the OS running the tests.
  test('desktop entry points at the installed updater', () {
    const installation = Installation('/home/me/.morpheus', Host(HostOs.linux, HostArch.x64));
    final entry = desktopEntry(installation, '/home/me/.morpheus/morpheus.ico');
    expect(entry, startsWith('[Desktop Entry]\n'));
    expect(entry, contains('Exec="${installation.updaterPath}"\n'));
    expect(entry, contains('Icon=/home/me/.morpheus/morpheus.ico\n'));
    expect(entry, contains('Terminal=false\n'));
  });

  group('desktopDir', () {
    late Directory home;

    setUp(() => home = Directory.systemTemp.createTempSync('morpheus_desktop_'));
    tearDown(() => home.deleteSync(recursive: true));

    String make(String name) => (Directory(p.join(home.path, name))..createSync()).path;

    test('uses the folder xdg-user-dir printed', () {
      make('Desktop');
      final scrivania = make('Scrivania');
      expect(desktopDir(home.path, '$scrivania\n'), scrivania);
    });

    test('falls back to ~/Desktop', () {
      final desktop = make('Desktop');
      expect(desktopDir(home.path, null), desktop);
      expect(desktopDir(home.path, '${home.path}\n'), desktop);
      expect(desktopDir(home.path, p.join(home.path, 'Missing')), desktop);
    });

    test('is null without a desktop folder', () {
      expect(desktopDir(home.path, null), isNull);
      expect(desktopDir(home.path, '${home.path}\n'), isNull);
    });
  });
}
