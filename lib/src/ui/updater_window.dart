/// A window that shows the updater log. Created by `launchGui` in `gui.dart`.
abstract interface class UpdaterWindow {
  /// Completes when the user closes the window.
  Future<void> get closed;

  void append(String line);
}
