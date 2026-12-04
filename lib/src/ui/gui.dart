import 'dart:convert';

import '../core/host.dart';
import '../core/installation.dart';
import '../generated/assets.g.dart';
import '../platforms/macos/process_window.dart';
import 'imgui_window.dart';
import 'native/library_loader.dart';
import 'native/morpheus_ui_bindings.dart';
import 'updater_window.dart';

export 'updater_window.dart';

/// Entry point of the GUI.
///
/// 1. extracts and loads the native `morpheus_ui` library ([loadUiLibrary]);
/// 2. opens the ImGui window through FFI ([ImGuiWindow.open] →
///    `morpheus_ui_open` in `native/src/api.cpp`).
///
/// On macOS the window runs in the extracted helper executable instead
/// ([ProcessWindow]), because Cocoa needs the main thread.
///
/// The window layout and theme live in `native/src/ui.cpp`.
/// Returns null when the GUI is unavailable; the caller should fall back to stdout.
Future<UpdaterWindow?> launchGui({required String title, required Installation installation}) async {
  if (installation.host.os == HostOs.macos) {
    final helper = await uiLibraryPath(installation);
    return helper == null ? null : ProcessWindow.open(helper, title: title, icon: base64Decode(morpheusIcoBase64));
  }
  final library = await loadUiLibrary(installation);
  if (library == null) return null;
  return ImGuiWindow.open(MorpheusUiBindings(library), title: title, icon: base64Decode(morpheusIcoBase64));
}
