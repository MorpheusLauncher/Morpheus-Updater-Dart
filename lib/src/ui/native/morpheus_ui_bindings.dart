import 'dart:ffi';

import 'package:ffi/ffi.dart';

/// Dart side of `native/include/morpheus_ui.h`. Keep the two in sync.
final class MorpheusUiBindings {
  MorpheusUiBindings(DynamicLibrary library)
    : _open = library.lookupFunction<Int32 Function(Pointer<Utf8>, Pointer<Uint8>, Int32), int Function(Pointer<Utf8>, Pointer<Uint8>, int)>('morpheus_ui_open'),
      _append = library.lookupFunction<Void Function(Pointer<Utf8>), void Function(Pointer<Utf8>)>('morpheus_ui_append'),
      _pump = library.lookupFunction<Void Function(), void Function()>('morpheus_ui_pump'),
      _isOpen = library.lookupFunction<Int32 Function(), int Function()>('morpheus_ui_is_open');

  final int Function(Pointer<Utf8>, Pointer<Uint8>, int) _open;
  final void Function(Pointer<Utf8>) _append;
  final void Function() _pump;
  final int Function() _isOpen;

  /// Creates the native window; the native side renders on its own thread.
  /// Not used on macOS, where the window lives in a helper process
  /// (`platforms/macos/process_window.dart`).
  bool open(String title, List<int> icon) => using((arena) {
    final iconBytes = arena<Uint8>(icon.length)..asTypedList(icon.length).setAll(0, icon);
    return _open(title.toNativeUtf8(allocator: arena), iconBytes, icon.length) != 0;
  });

  void append(String line) => using((arena) => _append(line.toNativeUtf8(allocator: arena)));

  /// No-op: kept for the C ABI (the native side renders on its own thread).
  void pump() => _pump();

  bool get isOpen => _isOpen() != 0;
}
