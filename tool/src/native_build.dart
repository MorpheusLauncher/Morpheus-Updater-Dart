import 'dart:io';

import 'package:path/path.dart' as p;

import 'cli.dart';

const nativeSourceDir = 'native';
const nativeBuildDir = 'build/native';
const nativeOutDir = '$nativeBuildDir/out';
const buildConfigs = ['Debug', 'Release', 'RelWithDebInfo', 'MinSizeRel'];

/// `morpheus_ui` alone is the macOS helper executable.
final _libraryName = RegExp(r'^morpheus_ui(\.(dll|so))?$');

final class BuildUiOptions {
  const BuildUiOptions({this.config = 'Release', this.embed = false, this.cmakeArgs = const []});

  /// `[--config <name>] [--embed] [-- <extra cmake configure args>]`
  factory BuildUiOptions.parse(List<String> args) {
    var config = 'Release';
    var embed = false;
    for (var i = 0; i < args.length; i++) {
      switch (args[i]) {
        case '--':
          return BuildUiOptions(config: config, embed: embed, cmakeArgs: args.sublist(i + 1));
        case '--embed':
          embed = true;
        case '--config':
          if (i + 1 >= args.length) throw const UsageException('--config needs a value');
          config = _checkConfig(args[++i]);
        case final arg when arg.startsWith('--config='):
          config = _checkConfig(arg.substring('--config='.length));
        case final arg:
          throw UsageException('Unknown argument: $arg');
      }
    }
    return BuildUiOptions(config: config, embed: embed);
  }

  final String config;
  final bool embed;
  final List<String> cmakeArgs;

  /// cmake invocations, run from the project root.
  List<List<String>> get cmakeCommands => [
    ['-S', nativeSourceDir, '-B', nativeBuildDir, '-DCMAKE_BUILD_TYPE=$config', ...cmakeArgs],
    ['--build', nativeBuildDir, '--config', config, '--parallel'],
  ];

  static String _checkConfig(String value) {
    if (!buildConfigs.contains(value)) throw UsageException('Unknown config "$value", expected one of ${buildConfigs.join(', ')}');
    return value;
  }
}

/// The single `morpheus_ui.{dll,so}` (macOS: the `morpheus_ui` executable) produced in [outDir].
String findUiLibrary(String outDir) {
  final dir = Directory(outDir);
  final matches = dir.existsSync()
      ? [
          for (final entry in dir.listSync())
            if (entry is File && _libraryName.hasMatch(p.basename(entry.path))) entry.path,
        ]
      : const <String>[];
  return switch (matches) {
    [final path] => path,
    [] => throw ToolException('No morpheus_ui library in $outDir'),
    _ => throw ToolException('Several morpheus_ui libraries in $outDir: ${matches.map(p.basename).join(', ')}'),
  };
}
