import 'dart:async';
import 'dart:io';

import 'package:morpheus_updater/morpheus_updater.dart';

Future<void> main(List<String> args) async {
  final log = UpdaterLog();
  final installation = Installation.forHost(Host.current);

  // 1. Move/refresh the updater binary in the install dir; if another copy
  //    takes over, this process is done.
  if (await _relocateIfNeeded(installation, log, args)) exit(0);

  // 2. Start the GUI (falls back to stdout when it is not available).
  final window = await launchGui(title: _windowTitle(), installation: installation);
  log.attach(window?.append ?? stdout.writeln);
  if (window != null) unawaited(window.closed.then((_) => exit(0)));

  // 3. Update and launch Morpheus. On failure keep the window open so the
  //    user can read the log.
  if (await Updater(installation, log).run()) exit(0);
  await window?.closed;
  exit(1);
}

String _windowTitle() => 'Morpheus Installer [${BuildConfig.channel.label.toUpperCase()}]';

/// Returns true when this process should exit because another copy of the
/// updater has taken over.
Future<bool> _relocateIfNeeded(Installation installation, UpdaterLog log, List<String> args) async {
  final SelfUpdateResult result;
  try {
    result = await SelfUpdater(installation).run(args);
  } catch (e) {
    log('Relocation error: $e');
    return false;
  }

  if (result == SelfUpdateResult.installed) {
    try {
      await createShortcut(installation);
    } catch (e) {
      log('Shortcut creation error: $e');
    }
  }
  return result != SelfUpdateResult.continueHere;
}
