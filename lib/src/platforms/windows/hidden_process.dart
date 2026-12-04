import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

import 'command_line.dart';
import 'win32.dart';

Future<int> runHidden(String executable, List<String> arguments) => Isolate.run(() => _runHidden(windowsCommandLine([executable, ...arguments])));

int _runHidden(String commandLine) => using((arena) {
  final startupInfo = arena<StartupInfo>()..ref.cb = sizeOf<StartupInfo>();
  final process = arena<ProcessInformation>();
  final created = createProcess(nullptr, commandLine.toNativeUtf16(allocator: arena), nullptr, nullptr, 0, Win32.createNoWindow, nullptr, nullptr, startupInfo, process);
  if (created == 0) throw StateError('CreateProcess failed: $commandLine');

  try {
    waitForSingleObject(process.ref.hProcess, Win32.infinite);
    final exitCode = arena<Uint32>();
    getExitCodeProcess(process.ref.hProcess, exitCode);
    return exitCode.value;
  } finally {
    closeHandle(process.ref.hProcess);
    closeHandle(process.ref.hThread);
  }
});
