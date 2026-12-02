import 'dart:io';

import 'src/cli.dart';
import 'src/pe.dart';

const _usage = '''
Marks a Windows executable as a GUI application, so no console window opens.

Usage: dart run tool/windows_gui_subsystem.dart <exe>''';

Future<void> main(List<String> args) => runTool(_usage, args, () async {
  if (args.length != 1) throw const UsageException('Expected exactly one executable');

  final exe = File(args.single);
  if (!exe.existsSync()) throw ToolException('File not found: ${exe.path}');

  final bytes = exe.readAsBytesSync();
  if (writeSubsystem(bytes, guiSubsystem) == guiSubsystem) {
    stdout.writeln('${exe.path} is already a Windows GUI application');
    return;
  }
  exe.writeAsBytesSync(bytes);
  stdout.writeln('Marked ${exe.path} as a Windows GUI application');
});
