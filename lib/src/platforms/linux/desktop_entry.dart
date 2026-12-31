import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/installation.dart';
import '../../core/process.dart';

const _fileName = 'morpheus-launcher.desktop';

/// Writes `~/.local/share/applications/morpheus-launcher.desktop` (applications
/// menu) and a copy in the user's desktop folder, when there is one.
Future<void> createDesktopEntry(Installation installation, String iconPath) async {
  final entry = desktopEntry(installation, iconPath);
  final home = installation.host.homeDir;

  final appsDir = Directory(p.join(home, '.local', 'share', 'applications'));
  await appsDir.create(recursive: true);
  await File(p.join(appsDir.path, _fileName)).writeAsString(entry);

  final desktop = desktopDir(home, await _run('xdg-user-dir', ['DESKTOP']));
  if (desktop == null) return;
  final shortcut = p.join(desktop, _fileName);
  await File(shortcut).writeAsString(entry);
  // Desktops only launch entries that are executable; GNOME also wants them
  // marked as trusted (gio is missing elsewhere, which is fine).
  await chmod('755', shortcut);
  await _run('gio', ['set', shortcut, 'metadata::trusted', 'true']);
}

/// The user's desktop folder: what `xdg-user-dir DESKTOP` printed ([xdgOutput]),
/// else `~/Desktop`. Null when it does not exist (headless systems);
/// `xdg-user-dir` prints the home directory when no desktop folder is set.
String? desktopDir(String homeDir, String? xdgOutput) {
  final xdg = xdgOutput?.trim() ?? '';
  final candidates = [if (xdg.isNotEmpty && !p.equals(xdg, homeDir)) xdg, p.join(homeDir, 'Desktop')];
  for (final dir in candidates) {
    if (Directory(dir).existsSync()) return dir;
  }
  return null;
}

/// Stdout of a command, or null when it is missing or fails.
Future<String?> _run(String executable, List<String> arguments) async {
  try {
    final result = await Process.run(executable, arguments);
    return result.exitCode == 0 ? result.stdout as String : null;
  } on ProcessException {
    return null;
  }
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
