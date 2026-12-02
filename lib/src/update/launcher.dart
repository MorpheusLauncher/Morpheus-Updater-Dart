import 'dart:async';
import 'dart:io';

import '../errors.dart';
import '../host/host.dart';
import '../install/installation.dart';
import '../logging/updater_log.dart';

const _closeDelay = Duration(seconds: 2);

Future<void> launchApp(Installation installation, UpdaterLog log) async {
  if (!installation.hasApp) throw UpdaterException('${installation.host.launcherApp} not found!');

  log('Starting Morpheus Launcher...');
  final process = await _start(installation);
  log('Launcher started! Closing installer...');

  final exitCode = await process.exitCode.then<int?>((code) => code).timeout(_closeDelay, onTimeout: () => null);
  final isMacOpenSuccess = installation.host.os == HostOs.macos && exitCode == 0;
  if (exitCode != null && !isMacOpenSuccess) throw UpdaterException('Launcher exited immediately with code $exitCode');
}

Future<Process> _start(Installation installation) {
  final (executable, args) = switch (installation.host.os) {
    HostOs.macos => ('open', [installation.appPath]),
    HostOs.windows || HostOs.linux => (installation.appPath, const <String>[]),
  };
  return Process.start(executable, args, workingDirectory: installation.dir, mode: ProcessStartMode.inheritStdio);
}
