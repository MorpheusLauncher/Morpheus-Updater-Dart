import 'build_config.dart';

abstract final class Endpoints {
  static const String website = 'https://morpheuslauncher.it';
  static final Uri versions = Uri.parse('$website/api/versions');

  static Uri download(ReleaseChannel channel, String file) => Uri.parse('$website/downloads${channel.downloadPath}/$file');
}
