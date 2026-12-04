abstract final class Endpoints {
  static const String host = 'morpheuslauncher.it';
  static const String _serverOverride = String.fromEnvironment('MORPHEUS_SERVER');
  static final Uri _base = _serverOverride.isEmpty ? Uri(scheme: 'https', host: host) : Uri.parse(_serverOverride);
  static final Uri versions = _base.replace(pathSegments: ['api', 'versions']);

  /// Files and SHA-256 of updaters and launcher packages, per channel.
  static final Uri hashes = _base.replace(pathSegments: ['api', 'hashes']);

  /// Resolves a URL from the server (usually a path such as
  /// `/downloads/launcher/stable/Launcher.jar`) against the server; null when
  /// it points to another origin.
  static Uri? resolve(String url) {
    final Uri resolved;
    try {
      resolved = _base.resolve(url);
    } on FormatException {
      return null;
    }
    return resolved.origin == _base.origin ? resolved : null;
  }
}
