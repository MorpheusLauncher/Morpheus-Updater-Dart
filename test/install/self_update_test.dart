import 'dart:io';

import 'package:morpheus_updater/src/host/host.dart';
import 'package:morpheus_updater/src/install/installation.dart';
import 'package:morpheus_updater/src/install/self_update.dart';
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
    final old = File('${installation.updaterPath}.old')..writeAsStringSync('old');
    final updater = SelfUpdater(installation, source: Uri.parse('http://127.0.0.1:9/never-called'));

    expect(await updater.run(const []), SelfUpdateResult.continueHere);
    expect(old.existsSync(), isFalse);
  });

  test('the skip flag also runs in place', () async {
    final updater = SelfUpdater(installation, source: Uri.parse('http://127.0.0.1:9/never-called'));
    expect(await updater.run(const [SelfUpdater.skipFlag]), SelfUpdateResult.continueHere);
  });
}
