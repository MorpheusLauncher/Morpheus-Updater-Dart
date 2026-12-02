import 'dart:io';

import 'package:morpheus_updater/src/host/host.dart';
import 'package:morpheus_updater/src/install/installation.dart';
import 'package:morpheus_updater/src/install/self_update.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory temp;
  late Installation installation;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('morpheus_self_');
    installation = Installation(temp.path, Host.current);
  });
  tearDown(() => temp.deleteSync(recursive: true));

  test('runs in place under `dart run` and cleans the previous binary', () async {
    // A plain binary: on macOS the previous updater is a whole .app bundle, covered below.
    final linux = Installation(temp.path, const Host(HostOs.linux, HostArch.x64));
    final old = File('${linux.updaterPath}.old')..writeAsStringSync('old');
    final updater = SelfUpdater(linux, source: Uri.parse('http://127.0.0.1:9/never-called'));

    expect(await updater.run(const []), SelfUpdateResult.continueHere);
    expect(old.existsSync(), isFalse);
  });

  test('cleans a previous macOS bundle (a folder)', () async {
    final mac = Installation(temp.path, const Host(HostOs.macos, HostArch.arm64));
    final old = Directory('${mac.updaterInstallPath}.old');
    Directory(p.join(old.path, 'Contents', 'MacOS')).createSync(recursive: true);

    expect(await SelfUpdater(mac, source: Uri.parse('http://127.0.0.1:9/never-called')).run(const []), SelfUpdateResult.continueHere);
    expect(old.existsSync(), isFalse);
  });

  test('enclosingAppBundle finds the .app around an executable', () {
    expect(enclosingAppBundle('/Volumes/Morpheus Stable/Morpheus Stable.app/Contents/MacOS/morpheus_updater'), '/Volumes/Morpheus Stable/Morpheus Stable.app');
    expect(enclosingAppBundle('/Users/me/Downloads/morpheus_updater'), isNull);
    expect(enclosingAppBundle('/tmp/Contents/MacOS/morpheus_updater'), isNull);
  });

  test('the skip flag also runs in place', () async {
    final updater = SelfUpdater(installation, source: Uri.parse('http://127.0.0.1:9/never-called'));
    expect(await updater.run(const [SelfUpdater.skipFlag]), SelfUpdateResult.continueHere);
  });
}
