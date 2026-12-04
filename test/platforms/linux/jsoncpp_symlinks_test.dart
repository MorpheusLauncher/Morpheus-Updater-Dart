import 'package:morpheus_updater/src/platforms/linux/jsoncpp_symlinks.dart';
import 'package:test/test.dart';

const _ldconfig = '''
1234 libs found in cache `/etc/ld.so.cache'
	libjsoncpp.so.25 (libc6,x86-64) => /usr/lib/x86_64-linux-gnu/libjsoncpp.so.25
	libjsoncpp.so.9 (libc6,x86-64) => /opt/old/libjsoncpp.so.9
	libssl.so.3 (libc6,x86-64) => /usr/lib/x86_64-linux-gnu/libssl.so.3
''';

void main() {
  final libraries = [for (final line in jsoncppLines(_ldconfig)) ?parseJsoncppLine(line)];

  test('matches only versioned libjsoncpp lines', () {
    expect(jsoncppLines(_ldconfig), hasLength(2));
    expect(libraries, [(path: '/usr/lib/x86_64-linux-gnu/libjsoncpp.so.25', version: '25'), (path: '/opt/old/libjsoncpp.so.9', version: '9')]);
  });

  test('ignores lines without a resolved path', () {
    expect(parseJsoncppLine('libjsoncpp.so.25 (libc6,x86-64)'), isNull);
  });

  test('compares versions numerically', () {
    expect(newestJsoncpp(libraries)?.version, '25');
    expect(newestJsoncpp([(path: 'a', version: '1.9.4'), (path: 'b', version: '1.10.0')])?.version, '1.10.0');
    expect(newestJsoncpp(const []), isNull);
  });
}
