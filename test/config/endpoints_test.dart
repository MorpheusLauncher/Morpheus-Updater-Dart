import 'package:morpheus_updater/src/config/endpoints.dart';
import 'package:test/test.dart';

void main() {
  test('versions and hashes APIs', () {
    expect(Endpoints.versions.toString(), 'https://morpheuslauncher.it/api/versions');
    expect(Endpoints.hashes.toString(), 'https://morpheuslauncher.it/api/hashes');
  });

  test('resolves server paths and absolute URLs on the same server', () {
    expect(Endpoints.resolve('/downloads/launcher/stable/Launcher.jar').toString(), 'https://morpheuslauncher.it/downloads/launcher/stable/Launcher.jar');
    expect(Endpoints.resolve('https://morpheuslauncher.it/downloads/x').toString(), 'https://morpheuslauncher.it/downloads/x');
  });

  test('refuses URLs on other servers', () {
    for (final url in ['https://evil.example/x', '//evil.example/x', 'http://morpheuslauncher.it/x']) {
      expect(Endpoints.resolve(url), isNull, reason: url);
    }
  });
}
