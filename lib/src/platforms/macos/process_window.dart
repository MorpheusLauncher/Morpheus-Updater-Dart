import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../ui/updater_window.dart';

const _readyLine = 'ready';
const _startTimeout = Duration(seconds: 15);

/// [UpdaterWindow] shown by the `morpheus_ui` helper process (macOS).
///
/// Cocoa only works on the process main thread, which the Dart VM keeps for
/// itself (`main()` runs on a pool thread), so the window cannot be opened
/// through FFI as on Windows/Linux. Protocol: `native/src/host_main.cpp`.
final class ProcessWindow implements UpdaterWindow {
  ProcessWindow._(this._process) {
    _process.stdin.done.then((_) {}, onError: (Object _) {}); // the helper may exit first
    _process.exitCode.then((_) {
      _exited = true;
      _closed.complete();
    });
  }

  final Process _process;
  final _closed = Completer<void>();
  var _exited = false;

  /// Starts [executable] and waits until its window is open; null when it fails.
  /// [icon] (an .ico) becomes the Dock icon: the helper is not an app bundle.
  static Future<ProcessWindow?> open(String executable, {required String title, required List<int> icon}) async {
    final iconDir = await Directory.systemTemp.createTemp('morpheus_ui_');
    try {
      final iconFile = File(p.join(iconDir.path, 'morpheus.ico'));
      await iconFile.writeAsBytes(icon, flush: true);
      return await _start(executable, [title, iconFile.path]);
    } finally {
      // The helper reads the icon before reporting it is ready.
      await iconDir.delete(recursive: true).then((_) {}, onError: (Object _) {});
    }
  }

  static Future<ProcessWindow?> _start(String executable, List<String> arguments) async {
    final Process process;
    try {
      process = await Process.start(executable, arguments);
    } on ProcessException catch (e) {
      stderr.writeln('Cannot start the UI helper, falling back to the console: $e');
      return null;
    }
    process.stderr.listen(stderr.add, onError: (Object _) {});

    final firstLine = process.stdout.transform(utf8.decoder).transform(const LineSplitter()).first;
    final ready = await firstLine.then((line) => line == _readyLine, onError: (Object _) => false).timeout(_startTimeout, onTimeout: () => false);
    if (ready) return ProcessWindow._(process);

    process.kill();
    stderr.writeln('The UI helper did not open a window (exit code ${await process.exitCode}), falling back to the console');
    return null;
  }

  @override
  Future<void> get closed => _closed.future;

  @override
  void append(String line) {
    if (!_exited) _process.stdin.writeln(escapeLine(line));
  }
}

/// One log line as sent to the helper: `\` and newlines escaped.
String escapeLine(String line) => line.replaceAll(r'\', r'\\').replaceAll('\n', r'\n');
