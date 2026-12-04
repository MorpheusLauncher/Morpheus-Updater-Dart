import '../host/host.dart';
import 'build_config.dart';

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
    (_, HostArch.riscv64) => null,
  };
}

/// Name of the updater the website serves for [host] on [channel], or null
/// when there is none, in which case the updater does not update itself:
/// `Morpheus-<Channel>.exe` on Windows, `Morpheus-<Channel>` on Linux and
/// `Morpheus-<Channel>.dmg` on macOS (a `.app` inside a DMG, see
/// [macosUpdaterSlice]).
String? updaterBinary(Host host, ReleaseChannel channel) => switch ((host.os, host.arch)) {
  (HostOs.windows, HostArch.x64) => 'Morpheus-${channel.label}.exe',
  (HostOs.linux, HostArch.x64) => 'Morpheus-${channel.label}',
  (HostOs.macos, _) => 'Morpheus-${channel.label}.dmg',
  _ => null,
};

/// The updater for [arch] inside the `Contents/MacOS` folder of the `.app` in
/// `Morpheus-<Channel>.dmg`. Dart executables cannot be merged with lipo, so the
/// bundle holds one per architecture next to a small universal launcher
/// (native/macos_launcher) that picks it.
String macosUpdaterSlice(HostArch arch) => 'morpheus_updater-${arch == HostArch.arm64 ? 'arm64' : 'x64'}';

const launcherJars = ['Launcher.jar', 'authlib-injector.jar'];
