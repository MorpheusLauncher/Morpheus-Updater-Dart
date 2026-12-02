import 'dart:typed_data';

import 'package:test/test.dart';

import '../../tool/src/cli.dart';
import '../../tool/src/pe.dart';

const _peOffset = 0x80;
const _optionalHeader = _peOffset + 24;

/// Minimal headers of a PE executable: MZ stub, PE signature, optional header.
Uint8List fakeExe({int magic = 0x20B, int subsystem = consoleSubsystem, int length = 0x200}) {
  final bytes = Uint8List(length);
  ByteData.sublistView(bytes)
    ..setUint16(0, 0x5A4D, Endian.little)
    ..setUint32(0x3C, _peOffset, Endian.little)
    ..setUint32(_peOffset, 0x00004550, Endian.little)
    ..setUint16(_optionalHeader, magic, Endian.little)
    ..setUint16(_optionalHeader + 68, subsystem, Endian.little);
  return bytes;
}

void main() {
  test('reads and writes the subsystem of PE32 and PE32+', () {
    for (final magic in [0x10B, 0x20B]) {
      final exe = fakeExe(magic: magic);
      expect(readSubsystem(exe), consoleSubsystem);
      expect(writeSubsystem(exe, guiSubsystem), consoleSubsystem);
      expect(readSubsystem(exe), guiSubsystem);
    }
  });

  test('changes only the subsystem field', () {
    final exe = fakeExe();
    final before = Uint8List.fromList(exe);
    writeSubsystem(exe, guiSubsystem);
    final changed = [
      for (var i = 0; i < exe.length; i++)
        if (exe[i] != before[i]) i,
    ];
    expect(changed, [_optionalHeader + 68]);
  });

  test('rejects files that are not PE executables', () {
    final notMz = fakeExe()..[0] = 0;
    final noPe = fakeExe()..[_peOffset] = 0;
    final badMagic = fakeExe(magic: 0x107);
    final truncated = Uint8List.sublistView(fakeExe(), 0, _optionalHeader + 60);
    final peOutOfRange = fakeExe();
    ByteData.sublistView(peOutOfRange).setUint32(0x3C, 0xFFFFFF, Endian.little);

    for (final bytes in [Uint8List(10), notMz, noPe, badMagic, truncated, peOutOfRange]) {
      expect(() => readSubsystem(bytes), throwsA(isA<ToolException>()));
    }
  });
}
