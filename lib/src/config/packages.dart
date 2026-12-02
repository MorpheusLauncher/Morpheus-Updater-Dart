import '../host/host.dart';

enum PackageFormat { zip, dmg }

final class GuiPackage {
  const GuiPackage.zip(this.file) : format = PackageFormat.zip;

  const GuiPackage.dmg(this.file) : format = PackageFormat.dmg;

  final String file;
  final PackageFormat format;

  static GuiPackage? forHost(Host host) => switch ((host.os, host.arch)) {
    (HostOs.windows, _) when host.isLegacyWindows => const GuiPackage.zip('morpheus_win_legacy.zip'),
    (HostOs.windows, HostArch.x64) => const GuiPackage.zip('morpheus_win.zip'),
    (HostOs.windows, HostArch.arm64) => const GuiPackage.zip('morpheus_win_aarch64.zip'),
    (HostOs.macos, HostArch.x64 || HostArch.arm64) => const GuiPackage.dmg('morpheus_osx.dmg'),
    (HostOs.linux, HostArch.x64) => const GuiPackage.zip('morpheus_tux.zip'),
    (HostOs.linux, HostArch.arm64) => const GuiPackage.zip('morpheus_tux_aarch64.zip'),
    (_, HostArch.riscv64) => null,
  };
}

String updaterBinary(Host host) {
  final os = switch (host.os) {
    HostOs.windows => 'win',
    HostOs.macos => 'osx',
    HostOs.linux => 'tux',
  };
  final arch = switch (host.arch) {
    HostArch.x64 => 'x64',
    HostArch.arm64 => 'aarch64',
    HostArch.riscv64 => 'riscv64',
  };
  return 'morpheus_updater_${os}_$arch${host.os == HostOs.windows ? '.exe' : ''}';
}

const launcherJars = ['Launcher.jar', 'authlib-injector.jar'];
