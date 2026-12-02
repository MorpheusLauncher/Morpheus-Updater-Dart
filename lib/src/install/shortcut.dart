import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../generated/assets.g.dart';
import '../host/host.dart';
import '../windows/hidden_process.dart';
import 'installation.dart';

Future<void> createShortcut(Installation installation) async {
  final iconPath = await _writeIcon(installation);
  switch (installation.host.os) {
    case HostOs.windows:
      await _createWindowsShortcut(installation, iconPath);
    case HostOs.linux:
      await _createDesktopEntry(installation, iconPath);
    case HostOs.macos:
      break;
  }
}

Future<String> _writeIcon(Installation installation) async {
  final icon = File(installation.path('morpheus.ico'));
  if (!await icon.exists()) await icon.writeAsBytes(base64Decode(morpheusIcoBase64));
  return icon.path;
}

Future<void> _createWindowsShortcut(Installation installation, String iconPath) async {
  final script = windowsShortcutScript(installation, iconPath);
  final encoded = base64Encode(Uint16List.fromList(script.codeUnits).buffer.asUint8List());
  await runHidden('powershell', ['-NoProfile', '-NonInteractive', '-EncodedCommand', encoded]);
}

/// PowerShell that creates `Morpheus Launcher.lnk` on the desktop.
String windowsShortcutScript(Installation installation, String iconPath) {
  String quote(String s) => "'${s.replaceAll("'", "''")}'";
  return [
    r"$d=[Environment]::GetFolderPath('Desktop')",
    r"$s=(New-Object -COM WScript.Shell).CreateShortcut((Join-Path $d 'Morpheus Launcher.lnk'))",
    '\$s.TargetPath=${quote(installation.updaterPath)}',
    '\$s.WorkingDirectory=${quote(installation.dir)}',
    '\$s.IconLocation=${quote(iconPath)}',
    r'$s.Save()',
  ].join(';');
}

Future<void> _createDesktopEntry(Installation installation, String iconPath) async {
  final appsDir = Directory(p.join(installation.host.homeDir, '.local', 'share', 'applications'));
  await appsDir.create(recursive: true);
  await File(p.join(appsDir.path, 'morpheus-launcher.desktop')).writeAsString(desktopEntry(installation, iconPath));
}

String desktopEntry(Installation installation, String iconPath) =>
    '''
[Desktop Entry]
Type=Application
Name=Morpheus Launcher
Exec="${installation.updaterPath}"
Icon=$iconPath
Terminal=false
Categories=Game;
''';
