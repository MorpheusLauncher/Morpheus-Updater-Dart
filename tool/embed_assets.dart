import 'dart:io';

import 'src/cli.dart';
import 'src/embed.dart';

const _usage = '''
Regenerates lib/src/generated/*.g.dart from the binary assets.

Usage: dart run tool/embed_assets.dart [--ui-library <path>]

  (no args)             embed the icon only; the updater logs to the console.
                        This is the state committed to the repository.
  --ui-library <path>   also embed a built morpheus_ui library (release builds).''';

Future<void> main(List<String> args) => runTool(_usage, args, () async {
  final uiLibrary = parseEmbedArgs(args);
  final result = embedAssets(findProjectRoot(), uiLibraryPath: uiLibrary);

  stdout.writeln('Embedded $iconAsset (${result.iconBytes} bytes)');
  stdout.writeln(switch (result.uiLibraryBytes) {
    null => 'No UI library embedded: the updater will log to the console',
    final bytes => 'Embedded $uiLibrary ($bytes bytes)',
  });
});
