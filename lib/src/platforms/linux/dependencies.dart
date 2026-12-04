import 'dart:io';

import '../../core/updater_log.dart';
import 'distro.dart';
import 'jsoncpp_symlinks.dart';
import 'libraries.dart';

final class _Dependency {
  const _Dependency(this.library, this.packages);

  final String library;
  final Map<LinuxDistro, String> packages;
}

const _dependencies = [
  _Dependency('libsecret-1', {
    LinuxDistro.debian: 'libsecret-1-dev',
    LinuxDistro.fedora: 'libsecret-devel',
    LinuxDistro.arch: 'libsecret',
    LinuxDistro.opensuse: 'libsecret-devel',
  }),
  _Dependency('libjsoncpp', {LinuxDistro.debian: 'libjsoncpp-dev', LinuxDistro.fedora: 'jsoncpp-devel', LinuxDistro.arch: 'jsoncpp', LinuxDistro.opensuse: 'jsoncpp-devel'}),
];

Future<void> ensureLinuxDependencies(UpdaterLog log) async {
  log('Checking system dependencies...');

  final osRelease = await OsRelease.read();
  log('Detected distro: ${osRelease.id}');

  final distro = LinuxDistro.fromOsRelease(osRelease);
  final missing = await _findMissing();
  if (missing.isNotEmpty) {
    final packages = [for (final dependency in missing) dependency.packages[distro] ?? dependency.packages[LinuxDistro.debian]!];
    log('Missing dependencies: ${_debugList(packages)}. Attempting installation...');
    await _install(distro, packages, log);
  }

  await ensureJsoncppSymlinks(log);
}

Future<List<_Dependency>> _findMissing() async {
  final ldconfigCache = await ldconfigOutput();
  return [
    for (final dependency in _dependencies)
      if (!await isLibraryPresent(dependency.library, ldconfigCache: ldconfigCache)) dependency,
  ];
}

Future<void> _install(LinuxDistro distro, List<String> packages, UpdaterLog log) async {
  final install = distro.installCommand;
  if (install == null) {
    log('Unsupported distribution for automatic installation. Please install dependencies manually.');
    return;
  }

  final command = ['pkexec', ...install, ...packages];
  log('Running: ${_debugList(command)}');

  final succeeded = await Process.run(command.first, command.sublist(1)).then((result) => result.exitCode == 0, onError: (Object _) => false);
  log(succeeded ? 'Dependencies installed successfully.' : 'Failed to install dependencies. You might need to install them manually.');
}

String _debugList(List<String> items) => '[${items.map((item) => '"$item"').join(', ')}]';
