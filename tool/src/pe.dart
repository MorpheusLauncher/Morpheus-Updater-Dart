import 'dart:typed_data';

import 'cli.dart';

const guiSubsystem = 2;
const consoleSubsystem = 3;

const _mzSignature = 0x5A4D; // "MZ"
const _peSignature = 0x00004550; // "PE\0\0"
const _peOffsetField = 0x3C;
const _coffHeaderSize = 20;
const _pe32Magic = 0x10B;
const _pe32PlusMagic = 0x20B;
const _subsystemOffset = 68; // Same in PE32 and PE32+ optional headers.

/// Offset of the Subsystem field, after validating the PE headers.
int subsystemOffset(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  if (bytes.length < 0x40 || data.getUint16(0, Endian.little) != _mzSignature) throw const ToolException('Not a PE executable: missing MZ header');

  final pe = data.getUint32(_peOffsetField, Endian.little);
  final optionalHeader = pe + 4 + _coffHeaderSize;
  final field = optionalHeader + _subsystemOffset;
  if (field + 2 > bytes.length) throw const ToolException('Not a PE executable: truncated headers');
  if (data.getUint32(pe, Endian.little) != _peSignature) throw const ToolException('Not a PE executable: missing PE signature');

  final magic = data.getUint16(optionalHeader, Endian.little);
  if (magic != _pe32Magic && magic != _pe32PlusMagic) throw ToolException('Unknown PE optional header magic 0x${magic.toRadixString(16)}');
  return field;
}

int readSubsystem(Uint8List bytes) => ByteData.sublistView(bytes).getUint16(subsystemOffset(bytes), Endian.little);

/// Sets the subsystem in place and returns the previous value.
int writeSubsystem(Uint8List bytes, int subsystem) {
  final offset = subsystemOffset(bytes);
  final data = ByteData.sublistView(bytes);
  final previous = data.getUint16(offset, Endian.little);
  data.setUint16(offset, subsystem, Endian.little);
  return previous;
}
