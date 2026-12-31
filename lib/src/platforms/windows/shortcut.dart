import 'dart:convert';
import 'dart:typed_data';

import '../../core/errors.dart';
import '../../core/installation.dart';
import 'hidden_process.dart';

Future<void> createWindowsShortcut(Installation installation, String iconPath) async {
  final script = windowsShortcutScript(installation, iconPath);
  final encoded = base64Encode(Uint16List.fromList(script.codeUnits).buffer.asUint8List());
  final exitCode = await runHidden('powershell', ['-NoProfile', '-NonInteractive', '-EncodedCommand', encoded]);
  if (exitCode != 0) throw UpdaterException('PowerShell exited with code $exitCode.');
}

/// PowerShell that creates `Morpheus Launcher.lnk` on the desktop. Any error
/// stops it, so PowerShell exits with a non-zero code.
String windowsShortcutScript(Installation installation, String iconPath) {
  String quote(String s) => "'${s.replaceAll("'", "''")}'";
  return [
    r"$ErrorActionPreference='Stop'",
    r"$d=[Environment]::GetFolderPath('Desktop')",
    r"$s=(New-Object -COM WScript.Shell).CreateShortcut((Join-Path $d 'Morpheus Launcher.lnk'))",
    '\$s.TargetPath=${quote(installation.updaterPath)}',
    '\$s.WorkingDirectory=${quote(installation.dir)}',
    '\$s.IconLocation=${quote(iconPath)}',
    r'$s.Save()',
  ].join(';');
}
