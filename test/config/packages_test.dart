import 'package:morpheus_updater/src/config/build_config.dart';
import 'package:morpheus_updater/src/config/packages.dart';
import 'package:morpheus_updater/src/host/host.dart';
import 'package:test/test.dart';

void main() {
  group('GuiPackage.forHost', () {
    test('picks the zip for each Windows and Linux architecture', () {
      expect(GuiPackage.forHost(const Host(HostOs.windows, HostArch.x64))?.file, 'morpheus_win_x64.zip');
      expect(GuiPackage.forHost(const Host(HostOs.windows, HostArch.arm64))?.file, 'morpheus_win_aarch64.zip');
      expect(GuiPackage.forHost(const Host(HostOs.linux, HostArch.x64))?.file, 'morpheus_tux_x64.zip');
      expect(GuiPackage.forHost(const Host(HostOs.linux, HostArch.arm64))?.file, 'morpheus_tux_aarch64.zip');
    });

    test('legacy Windows wins over architecture', () {
      final package = GuiPackage.forHost(const Host(HostOs.windows, HostArch.x64, isLegacyWindows: true))!;
      expect(package.file, 'morpheus_win_legacy.zip');
    });

    test('macOS ships a dmg per architecture', () {
      expect(GuiPackage.forHost(const Host(HostOs.macos, HostArch.x64))?.file, 'morpheus_mac_x64.dmg');
      final package = GuiPackage.forHost(const Host(HostOs.macos, HostArch.arm64))!;
      expect((package.file, package.format), ('morpheus_mac_aarch64.dmg', PackageFormat.dmg));
    });

    test('riscv64 has no GUI build', () {
      expect(GuiPackage.forHost(const Host(HostOs.linux, HostArch.riscv64)), isNull);
    });
  });

  group('updaterBinary', () {
    test('uses the website names for Windows and Linux x64', () {
      expect(updaterBinary(const Host(HostOs.windows, HostArch.x64), ReleaseChannel.stable), 'Morpheus-Stable.exe');
      expect(updaterBinary(const Host(HostOs.windows, HostArch.x64), ReleaseChannel.beta), 'Morpheus-Beta.exe');
      expect(updaterBinary(const Host(HostOs.linux, HostArch.x64), ReleaseChannel.stable), 'Morpheus-Stable');
      expect(updaterBinary(const Host(HostOs.linux, HostArch.x64), ReleaseChannel.beta), 'Morpheus-Beta');
    });

    test('macOS uses one universal DMG for both architectures', () {
      for (final arch in [HostArch.x64, HostArch.arm64]) {
        expect(updaterBinary(Host(HostOs.macos, arch), ReleaseChannel.stable), 'Morpheus-Stable.dmg');
        expect(updaterBinary(Host(HostOs.macos, arch), ReleaseChannel.beta), 'Morpheus-Beta.dmg');
      }
    });

    test('is null where the website publishes no binary', () {
      for (final host in const [Host(HostOs.windows, HostArch.arm64), Host(HostOs.linux, HostArch.arm64), Host(HostOs.linux, HostArch.riscv64)]) {
        expect(updaterBinary(host, ReleaseChannel.stable), isNull, reason: '$host');
      }
    });
  });
}
