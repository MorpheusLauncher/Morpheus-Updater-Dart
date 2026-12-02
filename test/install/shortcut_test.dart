import 'package:morpheus_updater/src/host/host.dart';
import 'package:morpheus_updater/src/install/installation.dart';
import 'package:morpheus_updater/src/install/shortcut.dart';
import 'package:test/test.dart';

void main() {
  // Paths are joined with the separator of the OS running the tests.
  test('desktop entry points at the installed updater', () {
    const installation = Installation('/home/me/.morpheus', Host(HostOs.linux, HostArch.x64));
    final entry = desktopEntry(installation, '/home/me/.morpheus/morpheus.ico');
    expect(entry, startsWith('[Desktop Entry]\n'));
    expect(entry, contains('Exec="${installation.updaterPath}"\n'));
    expect(entry, contains('Icon=/home/me/.morpheus/morpheus.ico\n'));
    expect(entry, contains('Terminal=false\n'));
  });

  test('Windows shortcut script escapes single quotes in paths', () {
    const installation = Installation(r"C:\Users\O'Brien\AppData\Roaming\.morpheus", Host(HostOs.windows, HostArch.x64));
    final script = windowsShortcutScript(installation, r"C:\Users\O'Brien\icon.ico");
    expect(script, contains("\$s.TargetPath='${installation.updaterPath.replaceAll("'", "''")}'"));
    expect(script, contains(r"$s.WorkingDirectory='C:\Users\O''Brien\AppData\Roaming\.morpheus'"));
    expect(script, contains(r"$s.IconLocation='C:\Users\O''Brien\icon.ico'"));
    expect(script, endsWith(r'$s.Save()'));
  });
}
