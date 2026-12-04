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
    final linux = Installation(temp.path, const Host(HostOs.linux, HostArch.x64));
    final old = File('${linux.updaterPath}.old')..writeAsStringSync('old');
    final updater = SelfUpdater(linux, source: Uri.parse('http://127.0.0.1:9/never-called'));

    expect(await updater.run(const []), SelfUpdateResult.continueHere);
    expect(old.existsSync(), isFalse);
  });

  test('on macOS also removes the .app bundle older updaters installed', () async {
    final mac = Installation(temp.path, const Host(HostOs.macos, HostArch.arm64));
    final legacy = Directory(p.join(mac.legacyUpdaterBundlePath, 'Contents', 'MacOS'))..createSync(recursive: true);
    final legacyOld = Directory('${mac.legacyUpdaterBundlePath}.old')..createSync();
    final old = File('${mac.updaterPath}.old')..writeAsStringSync('old');

    expect(await SelfUpdater(mac, source: Uri.parse('http://127.0.0.1:9/never-called')).run(const []), SelfUpdateResult.continueHere);
    expect(Directory(mac.legacyUpdaterBundlePath).existsSync(), isFalse);
    expect(legacy.existsSync(), isFalse);
    expect(legacyOld.existsSync(), isFalse);
    expect(old.existsSync(), isFalse);
  });

  test('the skip flag also runs in place', () async {
    final updater = SelfUpdater(installation, source: Uri.parse('http://127.0.0.1:9/never-called'));
    expect(await updater.run(const [SelfUpdater.skipFlag]), SelfUpdateResult.continueHere);
  });
}
