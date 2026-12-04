import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/installation.dart';

/// Writes `~/.local/share/applications/morpheus-launcher.desktop`.
Future<void> createDesktopEntry(Installation installation, String iconPath) async {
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
