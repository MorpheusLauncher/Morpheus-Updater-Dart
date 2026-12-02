import 'package:morpheus_updater/src/logging/updater_log.dart';
import 'package:test/test.dart';

void main() {
  test('keeps every line in order', () {
    final log = UpdaterLog()
      ..call('First installation')
      ..call('Starting download: Launcher.jar');
    expect(log.lines, ['First installation', 'Starting download: Launcher.jar']);
  });

  test('a sink attached later receives earlier lines first, then new ones', () {
    final log = UpdaterLog()..call('Relocation error: denied');
    final received = <String>[];
    log.attach(received.add);
    log('Local installation found');
    expect(received, ['Relocation error: denied', 'Local installation found']);
  });
}
