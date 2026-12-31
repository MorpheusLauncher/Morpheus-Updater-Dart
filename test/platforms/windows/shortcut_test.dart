import 'package:morpheus_updater/src/core/host.dart';
import 'package:morpheus_updater/src/core/installation.dart';
import 'package:morpheus_updater/src/platforms/windows/shortcut.dart';
import 'package:test/test.dart';

void main() {
  test('Windows shortcut script escapes single quotes in paths', () {
    const installation = Installation(r"C:\Users\O'Brien\AppData\Roaming\.morpheus", Host(HostOs.windows, HostArch.x64));
    final script = windowsShortcutScript(installation, r"C:\Users\O'Brien\icon.ico");
    expect(script, contains("\$s.TargetPath='${installation.updaterPath.replaceAll("'", "''")}'"));
    expect(script, contains(r"$s.WorkingDirectory='C:\Users\O''Brien\AppData\Roaming\.morpheus'"));
    expect(script, contains(r"$s.IconLocation='C:\Users\O''Brien\icon.ico'"));
    expect(script, startsWith(r"$ErrorActionPreference='Stop';"));
    expect(script, endsWith(r'$s.Save()'));
  });
}
