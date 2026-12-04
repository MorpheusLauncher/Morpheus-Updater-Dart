import 'package:morpheus_updater/src/platforms/linux/distro.dart';
import 'package:test/test.dart';

LinuxDistro detect(String osRelease) => LinuxDistro.fromOsRelease(OsRelease.parse(osRelease));

void main() {
  test('reads ID and ID_LIKE, ignoring quotes and other keys', () {
    final osRelease = OsRelease.parse('NAME="Linux Mint"\nID=linuxmint\nID_LIKE="ubuntu debian"\nVERSION_ID="22"');
    expect(osRelease.id, 'linuxmint');
    expect(osRelease.idLike, ['ubuntu', 'debian']);
  });

  test('falls back to unknown without an ID', () {
    expect(OsRelease.parse('NAME=Something').id, 'unknown');
  });

  test('detects derivatives through ID_LIKE', () {
    expect(detect('ID=linuxmint\nID_LIKE="ubuntu debian"'), LinuxDistro.debian);
    expect(detect('ID="rocky"\nID_LIKE="rhel centos fedora"'), LinuxDistro.fedora);
    expect(detect('ID=manjaro'), LinuxDistro.arch);
    expect(detect('ID="opensuse-tumbleweed"\nID_LIKE="opensuse suse"'), LinuxDistro.opensuse);
  });

  test('unknown distributions have no install command', () {
    expect(detect('ID=gentoo'), LinuxDistro.unknown);
    expect(LinuxDistro.unknown.installCommand, isNull);
  });
}
