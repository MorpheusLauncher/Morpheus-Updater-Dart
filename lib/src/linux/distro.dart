import 'dart:io';

final class OsRelease {
  const OsRelease({required this.id, this.idLike = const []});

  factory OsRelease.parse(String content) {
    String? value(String key) {
      for (final line in content.split('\n')) {
        if (line.startsWith('$key=')) return line.substring(key.length + 1).replaceAll('"', '').trim().toLowerCase();
      }
      return null;
    }

    return OsRelease(id: value('ID') ?? 'unknown', idLike: value('ID_LIKE')?.split(' ') ?? const []);
  }

  static Future<OsRelease> read() async {
    try {
      return OsRelease.parse(await File('/etc/os-release').readAsString());
    } on FileSystemException {
      return const OsRelease(id: 'unknown');
    }
  }

  final String id;
  final List<String> idLike;
}

enum LinuxDistro {
  debian(installCommand: ['apt-get', 'install', '-y']),
  fedora(installCommand: ['dnf', 'install', '-y']),
  arch(installCommand: ['pacman', '-S', '--noconfirm']),
  opensuse(installCommand: ['zypper', 'install', '-y']),
  unknown();

  const LinuxDistro({this.installCommand});

  final List<String>? installCommand;

  static const _matchers = [
    (arch, ['arch', 'manjaro']),
    (fedora, ['fedora', 'rhel', 'centos']),
    (opensuse, ['opensuse', 'suse']),
    (debian, ['debian', 'ubuntu']),
  ];

  static LinuxDistro fromOsRelease(OsRelease osRelease) {
    final ids = [osRelease.id, ...osRelease.idLike];
    for (final (distro, keywords) in _matchers) {
      if (keywords.any((keyword) => ids.any((id) => id.contains(keyword)))) return distro;
    }
    return unknown;
  }
}
