import 'package:morpheus_updater/src/core/build_config.dart';
import 'package:morpheus_updater/src/core/errors.dart';
import 'package:morpheus_updater/src/net/release_catalog.dart';
import 'package:test/test.dart';

void main() {
  final a = 'a' * 64;
  final b = 'B' * 64;
  final body =
      '''
{
  "stable": {
    "updater": { "windows-x64": { "file": "Morpheus-Stable-windows-x64.exe", "url": "/downloads/updater/stable/Morpheus-Stable-windows-x64.exe", "sha256": "$a" } },
    "launcher": {
      "Launcher.jar": { "url": "/downloads/launcher/stable/Launcher.jar", "sha256": "$b" },
      "evil.jar": { "url": "https://evil.example/evil.jar", "sha256": "$a" },
      "short.jar": { "url": "/downloads/launcher/stable/short.jar", "sha256": "abc" },
      "broken.jar": "nope"
    }
  },
  "beta": { "updater": {}, "launcher": {} }
}''';

  test('reads updater and launcher files of the channel', () {
    final catalog = parseReleaseCatalog(body, ReleaseChannel.stable);
    final updater = catalog.updater['windows-x64']!;
    expect(updater.url.toString(), 'https://morpheuslauncher.it/downloads/updater/stable/Morpheus-Stable-windows-x64.exe');
    expect(updater.sha256, a);
    final jar = catalog.launcherFile('Launcher.jar');
    expect(jar.url.toString(), 'https://morpheuslauncher.it/downloads/launcher/stable/Launcher.jar');
    expect(jar.sha256, 'b' * 64, reason: 'hashes are lowercased');
  });

  test('drops entries on other servers, with a bad hash or malformed', () {
    final catalog = parseReleaseCatalog(body, ReleaseChannel.stable);
    expect(catalog.launcher.keys, ['Launcher.jar']);
  });

  test('a file the server does not list is an error', () {
    final catalog = parseReleaseCatalog(body, ReleaseChannel.beta);
    expect(() => catalog.launcherFile('Launcher.jar'), throwsA(isA<UpdaterException>()));
  });

  test('rejects invalid JSON and a missing channel', () {
    for (final body in ['<html>', '{}', '[]', '{"stable": "1.0"}']) {
      expect(() => parseReleaseCatalog(body, ReleaseChannel.stable), throwsA(isA<UpdaterException>()), reason: body);
    }
  });
}
