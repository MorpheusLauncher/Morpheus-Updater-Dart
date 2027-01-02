import 'package:morpheus_updater/src/core/host.dart';
import 'package:morpheus_updater/src/core/packages.dart';
import 'package:test/test.dart';

void main() {
  group('GuiPackage.forHost', () {
    test('picks the zip for each Windows and Linux architecture', () {
      expect(GuiPackage.forHost(const Host(HostOs.windows, HostArch.x64))?.file, 'morpheus_win_x64.zip');
      expect(GuiPackage.forHost(const Host(HostOs.windows, HostArch.arm64))?.file, 'morpheus_win_aarch64.zip');
      expect(GuiPackage.forHost(const Host(HostOs.linux, HostArch.x64))?.file, 'morpheus_tux_x64.zip');
      expect(GuiPackage.forHost(const Host(HostOs.linux, HostArch.arm64))?.file, 'morpheus_tux_aarch64.zip');
      expect(GuiPackage.forHost(const Host(HostOs.linux, HostArch.riscv64))?.file, 'morpheus_tux_riscv64.zip');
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

    test('Windows on riscv64 has no GUI build', () {
      expect(GuiPackage.forHost(const Host(HostOs.windows, HostArch.riscv64)), isNull);
    });
  });

  group('updaterPlatform', () {
    test('matches the updater keys of /api/hashes', () {
      expect(updaterPlatform(const Host(HostOs.windows, HostArch.x64)), 'windows-x64');
      expect(updaterPlatform(const Host(HostOs.windows, HostArch.arm64)), 'windows-arm64');
      expect(updaterPlatform(const Host(HostOs.linux, HostArch.x64)), 'linux-x64');
      expect(updaterPlatform(const Host(HostOs.linux, HostArch.arm64)), 'linux-arm64');
      expect(updaterPlatform(const Host(HostOs.linux, HostArch.riscv64)), 'linux-riscv64');
    });

    test('legacy Windows has its own updater, built with an older Dart SDK', () {
      expect(updaterPlatform(const Host(HostOs.windows, HostArch.x64, isLegacyWindows: true)), 'windows-legacy');
    });

    test('macOS uses one universal DMG for both architectures', () {
      for (final arch in [HostArch.x64, HostArch.arm64]) {
        expect(updaterPlatform(Host(HostOs.macos, arch)), 'macos');
      }
    });

    test('the macOS DMG holds one thin updater per architecture', () {
      // Must match the names scripts/macos/package_app.sh and native/macos_launcher use.
      expect(macosUpdaterSlice(HostArch.arm64), 'morpheus_updater-arm64');
      expect(macosUpdaterSlice(HostArch.x64), 'morpheus_updater-x64');
    });
  });
}
