import 'dart:async';

import 'native/morpheus_ui_bindings.dart';
import 'updater_window.dart';

const _pumpInterval = Duration(milliseconds: 16);

/// [UpdaterWindow] backed by the native ImGui library (`native/`).
final class ImGuiWindow implements UpdaterWindow {
  ImGuiWindow._(this._ui) {
    Timer.periodic(_pumpInterval, _tick);
  }

  final MorpheusUiBindings _ui;
  final _closed = Completer<void>();

  static ImGuiWindow? open(MorpheusUiBindings ui, {required String title, required List<int> icon}) => ui.open(title, icon) ? ImGuiWindow._(ui) : null;

  @override
  Future<void> get closed => _closed.future;

  @override
  void append(String line) => _ui.append(line);

  void _tick(Timer timer) {
    _ui.pump();
    if (_ui.isOpen) return;
    timer.cancel();
    _closed.complete();
  }
}
