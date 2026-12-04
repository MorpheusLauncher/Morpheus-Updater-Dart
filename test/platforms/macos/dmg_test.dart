import 'package:morpheus_updater/src/platforms/macos/dmg.dart';
import 'package:test/test.dart';

void main() {
  test('parseMountPoint takes the last /Volumes entry', () {
    const output =
        '/dev/disk4          \tGUID_partition_scheme          \t\n'
        '/dev/disk4s1        \tApple_HFS                      \t/Volumes/Morpheus Launcher\n';
    expect(parseMountPoint(output), '/Volumes/Morpheus Launcher');
  });

  test('parseMountPoint returns null when nothing was mounted', () {
    expect(parseMountPoint(''), isNull);
    expect(parseMountPoint('/dev/disk4\tGUID_partition_scheme\t\n'), isNull);
  });
}
