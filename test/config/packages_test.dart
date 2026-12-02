import 'package:morpheus_updater/src/config/packages.dart';
import 'package:morpheus_updater/src/host/host.dart';
import 'package:test/test.dart';

void main() {
  group('GuiPackage.forHost', () {
    test('picks the zip for each Windows and Linux architecture', () {
      expect(GuiPackage.forHost(const Host(HostOs.windows, HostArch.x64))?.file, 'morpheus_win.zip');
      expect(GuiPackage.forHost(const Host(HostOs.windows, HostArch.arm64))?.file, 'morpheus_win_aarch64.zip');
      expect(GuiPackage.forHost(const Host(HostOs.linux, HostArch.x64))?.file, 'morpheus_tux.zip');
    });

    test('legacy Windows wins over architecture', () {
      final package = GuiPackage.forHost(const Host(HostOs.windows, HostArch.x64, isLegacyWindows: true))!;
      expect(package.file, 'morpheus_win_legacy.zip');
    });

    test('macOS ships a universal dmg', () {
      for (final arch in [HostArch.x64, HostArch.arm64]) {
        final package = GuiPackage.forHost(Host(HostOs.macos, arch))!;
        expect((package.file, package.format), ('morpheus_osx.dmg', PackageFormat.dmg));
      }
    });

    test('riscv64 has no GUI build', () {
      expect(GuiPackage.forHost(const Host(HostOs.linux, HostArch.riscv64)), isNull);
    });
  });

  test('updaterBinary matches the CI asset names', () {
    expect(updaterBinary(const Host(HostOs.windows, HostArch.arm64)), 'morpheus_updater_win_aarch64.exe');
    expect(updaterBinary(const Host(HostOs.macos, HostArch.x64)), 'morpheus_updater_osx_x64');
    expect(updaterBinary(const Host(HostOs.linux, HostArch.riscv64)), 'morpheus_updater_tux_riscv64');
  });
}
