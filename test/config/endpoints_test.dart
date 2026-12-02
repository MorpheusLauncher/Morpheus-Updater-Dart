import 'package:morpheus_updater/src/config/build_config.dart';
import 'package:morpheus_updater/src/config/endpoints.dart';
import 'package:test/test.dart';

void main() {
  test('versions API', () {
    expect(Endpoints.versions.toString(), 'https://morpheuslauncher.it/api/versions');
  });

  test('launcher packages live under /downloads/launcher/<channel>/', () {
    expect(Endpoints.launcherFile(ReleaseChannel.stable, 'Launcher.jar').toString(), 'https://morpheuslauncher.it/downloads/launcher/stable/Launcher.jar');
    expect(Endpoints.launcherFile(ReleaseChannel.beta, 'morpheus_win_x64.zip').toString(), 'https://morpheuslauncher.it/downloads/launcher/beta/morpheus_win_x64.zip');
  });

  test('updater binaries live under /downloads/updater/<channel>/', () {
    expect(Endpoints.updaterFile(ReleaseChannel.stable, 'Morpheus-Stable.exe').toString(), 'https://morpheuslauncher.it/downloads/updater/stable/Morpheus-Stable.exe');
    expect(Endpoints.updaterFile(ReleaseChannel.beta, 'Morpheus-Beta').toString(), 'https://morpheuslauncher.it/downloads/updater/beta/Morpheus-Beta');
  });
}
