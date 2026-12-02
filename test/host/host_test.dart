import 'package:morpheus_updater/src/host/host.dart';
import 'package:test/test.dart';

void main() {
  test('windowsMajorVersion parses Platform.operatingSystemVersion', () {
    expect(Host.windowsMajorVersion('"Windows 7 Ultimate" 6.1 (Build 7601)'), 6);
    expect(Host.windowsMajorVersion('"Windows 10 Pro" 10.0 (Build 19045)'), 10);
    expect(Host.windowsMajorVersion('Linux 6.8.0-generic'), isNull);
  });

  test('file names depend on the OS', () {
    expect(const Host(HostOs.windows, HostArch.x64).launcherApp, 'morpheus_launcher_gui.exe');
    expect(const Host(HostOs.macos, HostArch.arm64).launcherApp, 'morpheus_launcher_gui.app');
    expect(const Host(HostOs.linux, HostArch.x64).launcherApp, 'morpheus_launcher_gui');
    expect(const Host(HostOs.windows, HostArch.arm64).updaterExe, 'morpheus_updater.exe');
    expect(const Host(HostOs.linux, HostArch.riscv64).updaterExe, 'morpheus_updater');
    expect(const Host(HostOs.macos, HostArch.x64).updaterBundle, 'morpheus_updater.app');
    expect(const Host(HostOs.windows, HostArch.x64).updaterBundle, isNull);
  });

  test('current host is detected', () {
    expect(Host.current.toString(), matches(RegExp(r'^(windows|macos|linux)-(x64|arm64|riscv64)$')));
  });
}
