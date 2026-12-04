import 'dart:convert';
import 'dart:io';

import '../core/host.dart';
import '../core/installation.dart';
import '../generated/assets.g.dart';
import '../platforms/linux/desktop_entry.dart';
import '../platforms/windows/shortcut.dart';

/// Desktop shortcut to the installed updater: a `.lnk` on Windows, a
/// `.desktop` entry on Linux, nothing on macOS (the user keeps the DMG app).
Future<void> createShortcut(Installation installation) async {
  final iconPath = await _writeIcon(installation);
  switch (installation.host.os) {
    case HostOs.windows:
      await createWindowsShortcut(installation, iconPath);
    case HostOs.linux:
      await createDesktopEntry(installation, iconPath);
    case HostOs.macos:
      break;
  }
}

Future<String> _writeIcon(Installation installation) async {
  final icon = File(installation.path('morpheus.ico'));
  if (!await icon.exists()) await icon.writeAsBytes(base64Decode(morpheusIcoBase64));
  return icon.path;
}
