import 'host.dart';

enum PackageFormat { zip, dmg }

final class GuiPackage {
  const GuiPackage.zip(this.file) : format = PackageFormat.zip;

  const GuiPackage.dmg(this.file) : format = PackageFormat.dmg;

  final String file;
  final PackageFormat format;

  /// `morpheus_<os>_<arch>.zip` under `/downloads/launcher/<channel>/`, except
  /// on macOS: one `morpheus_osx_universal.dmg` holding a universal `.app`.
  static GuiPackage? forHost(Host host) => switch ((host.os, host.arch)) {
    (HostOs.windows, _) when host.isLegacyWindows => const GuiPackage.zip('morpheus_win_legacy.zip'),
    (HostOs.windows, HostArch.x64) => const GuiPackage.zip('morpheus_win_x64.zip'),
    (HostOs.windows, HostArch.arm64) => const GuiPackage.zip('morpheus_win_aarch64.zip'),
    (HostOs.macos, _) => const GuiPackage.dmg('morpheus_osx_universal.dmg'),
    (HostOs.linux, HostArch.x64) => const GuiPackage.zip('morpheus_tux_x64.zip'),
    (HostOs.linux, HostArch.arm64) => const GuiPackage.zip('morpheus_tux_aarch64.zip'),
    (HostOs.linux, HostArch.riscv64) => const GuiPackage.zip('morpheus_tux_riscv64.zip'),
    (HostOs.windows, HostArch.riscv64) => null,
  };
}

/// Key of the updater for [host] in the `updater` files of `/api/hashes`:
/// `windows-<arch>`, `linux-<arch>`, `windows-legacy` for Windows 7 / 8.x (built
/// with the last Dart SDK that runs there: the others would not start), or
/// `macos` for the one universal DMG (a `.app` inside a DMG, see
/// [macosUpdaterSlice]).
String? updaterPlatform(Host host) => switch ((host.os, host.arch)) {
  (HostOs.macos, _) => 'macos',
  (HostOs.windows, _) when host.isLegacyWindows => 'windows-legacy',
  (HostOs.windows, HostArch.riscv64) => null,
  (HostOs.windows, final arch) || (HostOs.linux, final arch) => '${host.os.name}-${arch.name}',
};

/// The updater for [arch] inside the `Contents/MacOS` folder of the `.app` in
/// `Morpheus-<Channel>.dmg`. Dart executables cannot be merged with lipo, so the
/// bundle holds one per architecture next to a small universal launcher
/// (native/macos_launcher) that picks it.
String macosUpdaterSlice(HostArch arch) => 'morpheus_updater-${arch == HostArch.arm64 ? 'arm64' : 'x64'}';

const launcherJars = ['Launcher.jar', 'authlib-injector.jar'];
