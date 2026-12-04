import 'dart:io';

Future<void> chmod(String mode, String path) async {
  if (Platform.isWindows) return;
  await Process.run('chmod', [mode, path]);
}
