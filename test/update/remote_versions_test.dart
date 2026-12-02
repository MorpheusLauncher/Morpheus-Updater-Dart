import 'package:morpheus_updater/src/config/build_config.dart';
import 'package:morpheus_updater/src/errors.dart';
import 'package:morpheus_updater/src/update/remote_versions.dart';
import 'package:test/test.dart';

void main() {
  const body = '{"stable": "1.2.0", "beta": " 1.3.0-beta.4\\n"}';

  test('reads the version of each channel, trimmed', () {
    expect(parseChannelVersion(body, ReleaseChannel.stable), '1.2.0');
    expect(parseChannelVersion(body, ReleaseChannel.beta), '1.3.0-beta.4');
  });

  test('rejects invalid JSON', () {
    expect(() => parseChannelVersion('<html>', ReleaseChannel.stable), throwsA(isA<UpdaterException>()));
  });

  test('rejects a missing or non-string version', () {
    for (final body in ['{}', '[]', '{"stable": 12}', '{"beta": "1.0"}']) {
      expect(() => parseChannelVersion(body, ReleaseChannel.stable), throwsA(isA<UpdaterException>()), reason: body);
    }
  });
}
