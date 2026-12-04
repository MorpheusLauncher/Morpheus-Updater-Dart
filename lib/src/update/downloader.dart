import 'dart:io';

import '../config/build_config.dart';
import '../config/packages.dart';
import '../install/installation.dart';
import '../install/package_installer.dart';
import '../logging/updater_log.dart';
import '../net/http.dart';
import 'release_catalog.dart';

const _catalogTimeout = Duration(seconds: 10);

Future<bool> downloadAll(Installation installation, ReleaseChannel channel, GuiPackage? package, UpdaterLog log) async {
  final ReleaseCatalog catalog;
  try {
    catalog = await fetchReleaseCatalog(channel, timeout: _catalogTimeout);
  } catch (e) {
    log('Error: cannot read the file list from the server -> $e');
    return false;
  }

  await installation.create();
  final client = HttpClient();
  try {
    final results = await Future.wait([
      if (package != null) _downloadAndInstall(client, installation, catalog, package, log),
      for (final jar in launcherJars) _download(client, installation, catalog, jar, log),
    ]);
    log('All downloads and extractions completed!');
    return results.every((ok) => ok);
  } finally {
    client.close();
  }
}

Future<bool> _downloadAndInstall(HttpClient client, Installation installation, ReleaseCatalog catalog, GuiPackage package, UpdaterLog log) async =>
    await _download(client, installation, catalog, package.file, log) && await installGuiPackage(installation, package, log);

Future<bool> _download(HttpClient client, Installation installation, ReleaseCatalog catalog, String file, UpdaterLog log) async {
  log('Starting download: $file');
  try {
    final remote = catalog.launcherFile(file);
    await downloadFile(client, remote.url, installation.path(file), expectedSha256: remote.sha256);
  } catch (e) {
    log('Error: $file -> $e');
    return false;
  }
  log('Completed: $file (SHA-256 verified)');
  return true;
}
