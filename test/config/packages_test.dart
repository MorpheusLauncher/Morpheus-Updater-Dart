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

    test('macOS ships one universal dmg for both architectures', () {
      for (final arch in [HostArch.x64, HostArch.arm64]) {
        final package = GuiPackage.forHost(Host(HostOs.macos, arch))!;
        expect((package.file, package.format), ('morpheus_osx_universal.dmg', PackageFormat.dmg));
      }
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

    test('the macOS DMG holds one thin updater per architecture', () {
      // Must match the names the macos-app job of build.yml and native/macos_launcher use.
      expect(macosUpdaterSlice(HostArch.arm64), 'morpheus_updater-arm64');
      expect(macosUpdaterSlice(HostArch.x64), 'morpheus_updater-x64');
    });

    test('is null where the website publishes no binary', () {
      for (final host in const [Host(HostOs.windows, HostArch.arm64), Host(HostOs.linux, HostArch.arm64), Host(HostOs.linux, HostArch.riscv64)]) {
        expect(updaterBinary(host, ReleaseChannel.stable), isNull, reason: '$host');
      }
    });
  });
}
