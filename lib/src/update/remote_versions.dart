import 'dart:convert';

import '../config/build_config.dart';
import '../config/endpoints.dart';
import '../errors.dart';
import '../net/http.dart';

Future<String> fetchChannelVersion(ReleaseChannel channel, {Duration? timeout}) async => parseChannelVersion(await fetchString(Endpoints.versions, timeout: timeout), channel);

/// Reads `{"stable": "...", "beta": "..."}` from the versions endpoint.
String parseChannelVersion(String body, ReleaseChannel channel) {
  final Object? json;
  try {
    json = jsonDecode(body);
  } on FormatException {
    throw const UpdaterException('error decoding response body');
  }
  final version = json is Map ? json[channel.key] : null;
  if (version is! String) throw UpdaterException("Missing '${channel.key}' version in server response");
  return version.trim();
}
