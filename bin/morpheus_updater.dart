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
  log.attach(window?.append ?? (line) => stdout.writeln(line));
  if (window != null) unawaited(window.closed.then((_) => exit(0)));
  await _ensureShortcut(installation, log);

  // 3. Update and launch Morpheus. On failure, or when there is no app to
  //    launch on this platform (riscv64), keep the window open so the user
  //    can read the log.
  final updater = Updater(installation, log);
  final success = await updater.run();
  if (success && updater.package != null) exit(0);
  await window?.closed;
  exit(success ? 0 : 1);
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

  return result != SelfUpdateResult.continueHere;
}

/// Creates the desktop shortcut the first time the installed updater runs.
/// Done here, not in the copy that installs it, so a failure shows in the
/// window.
Future<void> _ensureShortcut(Installation installation, UpdaterLog log) async {
  if (!BuildConfig.isCompiled) return;
  try {
    await createShortcut(installation);
  } catch (e) {
    log('Shortcut creation error: $e');
  }
}
