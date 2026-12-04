/// Builds a Windows command line that `CommandLineToArgvW` / the MSVC runtime
/// split back into exactly [arguments].
String windowsCommandLine(List<String> arguments) => arguments.map(quoteWindowsArgument).join(' ');

String quoteWindowsArgument(String argument) {
  if (argument.isNotEmpty && !argument.contains(RegExp(r'[\s"]'))) return argument;
  // Backslashes are literal unless they precede a quote: those (and the ones
  // before the closing quote we add) are doubled, and the quote is escaped.
  final escaped = argument.replaceAllMapped(RegExp(r'(\\*)"'), (m) => '${m[1]}${m[1]}\\"').replaceAllMapped(RegExp(r'(\\+)$'), (m) => '${m[1]}${m[1]}');
  return '"$escaped"';
}
