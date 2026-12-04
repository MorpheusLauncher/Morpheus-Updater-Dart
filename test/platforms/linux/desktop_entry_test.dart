import 'package:morpheus_updater/src/core/host.dart';
import 'package:morpheus_updater/src/core/installation.dart';
import 'package:morpheus_updater/src/platforms/linux/desktop_entry.dart';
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
}
