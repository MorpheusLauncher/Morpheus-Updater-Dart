import 'package:morpheus_updater/src/platforms/windows/command_line.dart';
import 'package:test/test.dart';

void main() {
  group('quoteWindowsArgument', () {
    test('leaves simple arguments alone', () {
      expect(quoteWindowsArgument('-NoProfile'), '-NoProfile');
      expect(quoteWindowsArgument(r'C:\dir\file.exe'), r'C:\dir\file.exe');
    });

    test('quotes empty arguments and whitespace', () {
      expect(quoteWindowsArgument(''), '""');
      expect(quoteWindowsArgument('a b'), '"a b"');
      expect(quoteWindowsArgument('a\tb'), '"a\tb"');
    });

    test('escapes quotes and the backslashes before them', () {
      expect(quoteWindowsArgument('say "hi"'), r'"say \"hi\""');
      expect(quoteWindowsArgument(r'a\"b'), r'"a\\\"b"');
    });

    test('doubles trailing backslashes before the closing quote', () {
      expect(quoteWindowsArgument(r'C:\my dir\'), r'"C:\my dir\\"');
      expect(quoteWindowsArgument(r'C:\my dir\\'), r'"C:\my dir\\\\"');
    });

    test('keeps backslashes not followed by a quote', () {
      expect(quoteWindowsArgument(r'C:\my dir\file'), r'"C:\my dir\file"');
    });
  });

  test('windowsCommandLine joins quoted arguments', () {
    expect(windowsCommandLine(['powershell', '-Command', 'Write-Host "a b"']), r'powershell -Command "Write-Host \"a b\""');
  });
}
