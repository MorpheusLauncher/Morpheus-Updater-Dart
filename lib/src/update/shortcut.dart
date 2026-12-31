import 'dart:convert';
import 'dart:io';

import '../core/host.dart';
import '../core/installation.dart';
import '../generated/assets.g.dart';
import '../platforms/linux/desktop_entry.dart';
import '../platforms/windows/shortcut.dart';

/// Written once the shortcut has been created, so one the user deleted is not
/// brought back on the next start.
const shortcutMarker = 'shortcut.created';

/// Desktop shortcut to the installed updater: a `.lnk` on Windows, a
/// `.desktop` entry (applications menu and desktop) on Linux, nothing on macOS
/// (the user keeps the DMG app).
///
/// Created once per installation: does nothing when the updater is not
/// installed yet or when [shortcutMarker] exists.
Future<void> createShortcut(Installation installation) async {
  final marker = File(installation.path(shortcutMarker));
  if (await marker.exists() || !await File(installation.updaterPath).exists()) return;

  switch (installation.host.os) {
    case HostOs.windows:
      await createWindowsShortcut(installation, await _writeIcon(installation));
    case HostOs.linux:
      await createDesktopEntry(installation, await _writeIcon(installation));
    case HostOs.macos:
      break;
  }
  await marker.writeAsString('');
}

Future<String> _writeIcon(Installation installation) async {
  final icon = File(installation.path('morpheus.ico'));
  if (!await icon.exists()) await icon.writeAsBytes(base64Decode(morpheusIcoBase64));
  return icon.path;
}
