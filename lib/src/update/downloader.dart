import 'dart:io';

import '../config/build_config.dart';
import '../config/endpoints.dart';
import '../config/packages.dart';
import '../install/installation.dart';
import '../install/package_installer.dart';
import '../logging/updater_log.dart';
import '../net/http.dart';

Future<bool> downloadAll(Installation installation, ReleaseChannel channel, GuiPackage? package, UpdaterLog log) async {
  await installation.create();
  final client = HttpClient();
  try {
    final results = await Future.wait([
      if (package != null) _downloadAndInstall(client, installation, channel, package, log),
      for (final jar in launcherJars) _download(client, installation, channel, jar, log),
    ]);
    log('All downloads and extractions completed!');
    return results.every((ok) => ok);
  } finally {
    client.close();
  }
}

Future<bool> _downloadAndInstall(HttpClient client, Installation installation, ReleaseChannel channel, GuiPackage package, UpdaterLog log) async =>
    await _download(client, installation, channel, package.file, log) && await installGuiPackage(installation, package, log);

Future<bool> _download(HttpClient client, Installation installation, ReleaseChannel channel, String file, UpdaterLog log) async {
  log('Starting download: $file');
  try {
    await downloadFile(client, Endpoints.launcherFile(channel, file), installation.path(file));
  } catch (e) {
    log('Error: $file -> $e');
    return false;
  }
  log('Completed: $file');
  return true;
}
