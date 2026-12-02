import 'dart:io';

import 'package:morpheus_updater/src/config/packages.dart';
import 'package:morpheus_updater/src/host/host.dart';
import 'package:morpheus_updater/src/install/installation.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory temp;
  late Installation installation;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('morpheus_install_');
    installation = Installation(temp.path, const Host(HostOs.linux, HostArch.x64));
  });
  tearDown(() => temp.deleteSync(recursive: true));

  test('paths live in the installation folder', () {
    expect(installation.appPath, p.join(temp.path, 'morpheus_launcher_gui'));
    expect(installation.updaterPath, p.join(temp.path, 'morpheus_updater'));
    expect(installation.updaterInstallPath, installation.updaterPath);
  });

  test('on macOS the updater is a .app bundle', () {
    final mac = Installation(temp.path, const Host(HostOs.macos, HostArch.arm64));
    expect(mac.updaterInstallPath, p.join(temp.path, 'morpheus_updater.app'));
    expect(mac.updaterPath, p.join(temp.path, 'morpheus_updater.app', 'Contents', 'MacOS', 'morpheus_updater'));
  });

  group('version.txt', () {
    test('missing or blank means no version', () async {
      expect(await installation.readVersion(), isNull);
      File(installation.path('version.txt')).writeAsStringSync('  \n');
      expect(await installation.readVersion(), isNull);
    });

    test('round-trips and reads only the first line', () async {
      await installation.writeVersion('1.2.3');
      expect(await installation.readVersion(), '1.2.3');
      File(installation.path('version.txt')).writeAsStringSync(' 2.0.0 \nnotes\n');
      expect(await installation.readVersion(), '2.0.0');
    });
  });

  test('detects the app as a file or a folder (macOS .app)', () {
    expect(installation.hasApp, isFalse);
    File(installation.appPath).writeAsStringSync('');
    expect(installation.hasApp, isTrue);

    final mac = Installation(temp.path, const Host(HostOs.macos, HostArch.arm64));
    Directory(mac.appPath).createSync();
    expect(mac.hasApp, isTrue);
  });

  test('needs every launcher jar', () {
    expect(installation.hasLauncherJars, isFalse);
    File(installation.path(launcherJars.first)).writeAsStringSync('');
    expect(installation.hasLauncherJars, isFalse);
    for (final jar in launcherJars) {
      File(installation.path(jar)).writeAsStringSync('');
    }
    expect(installation.hasLauncherJars, isTrue);
  });

  test('create makes the folder', () async {
    final nested = Installation(p.join(temp.path, 'a', 'b'), installation.host);
    await nested.create();
    expect(Directory(nested.dir).existsSync(), isTrue);
  });
}
