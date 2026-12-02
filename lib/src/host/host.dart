import 'dart:ffi' show Abi;
import 'dart:io';

enum HostOs { windows, macos, linux }

enum HostArch { x64, arm64, riscv64 }

final class Host {
  const Host(this.os, this.arch, {this.isLegacyWindows = false});

  static final Host current = _detect();

  final HostOs os;
  final HostArch arch;
  final bool isLegacyWindows;

  String get launcherApp => switch (os) {
    HostOs.windows => 'morpheus_launcher_gui.exe',
    HostOs.macos => 'morpheus_launcher_gui.app',
    HostOs.linux => 'morpheus_launcher_gui',
  };

  String get updaterExe => os == HostOs.windows ? 'morpheus_updater.exe' : 'morpheus_updater';

  /// On macOS the updater is a `.app` bundle with [updaterExe] in
  /// `Contents/MacOS`; elsewhere it is the bare executable.
  String? get updaterBundle => os == HostOs.macos ? 'morpheus_updater.app' : null;

  String get homeDir {
    final home = Platform.environment[os == HostOs.windows ? 'USERPROFILE' : 'HOME'];
    if (home == null || home.isEmpty) throw StateError('Cannot determine home directory');
    return home;
  }

  @override
  String toString() => '${os.name}-${arch.name}';

  static Host _detect() {
    final (os, arch) = switch (Abi.current()) {
      Abi.windowsX64 => (HostOs.windows, HostArch.x64),
      Abi.windowsArm64 => (HostOs.windows, HostArch.arm64),
      Abi.macosX64 => (HostOs.macos, HostArch.x64),
      Abi.macosArm64 => (HostOs.macos, HostArch.arm64),
      Abi.linuxX64 => (HostOs.linux, HostArch.x64),
      Abi.linuxArm64 => (HostOs.linux, HostArch.arm64),
      Abi.linuxRiscv64 => (HostOs.linux, HostArch.riscv64),
      final abi => throw UnsupportedError('Unsupported platform: $abi'),
    };
    return Host(os, arch, isLegacyWindows: os == HostOs.windows && windowsMajorVersion(Platform.operatingSystemVersion) == 6);
  }

  /// Major version from `Platform.operatingSystemVersion` on Windows, e.g.
  /// `"Windows 7" 6.1 (Build 7601)` -> 6.
  static int? windowsMajorVersion(String osVersion) {
    final match = RegExp(r'(\d+)\.\d+ \(Build').firstMatch(osVersion);
    return match == null ? null : int.parse(match.group(1)!);
  }
}
