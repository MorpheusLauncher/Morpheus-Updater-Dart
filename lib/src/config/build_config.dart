enum ReleaseChannel {
  stable(key: 'stable', label: 'Stable'),
  beta(key: 'beta', label: 'Beta');

  const ReleaseChannel({required this.key, required this.label});

  /// Key in `/api/versions` and folder name under `/downloads/launcher/` and
  /// `/downloads/updater/`.
  final String key;
  final String label;
}

abstract final class BuildConfig {
  static const ReleaseChannel channel = bool.fromEnvironment('MORPHEUS_BETA', defaultValue: true) ? ReleaseChannel.beta : ReleaseChannel.stable;
  static const bool isCompiled = bool.fromEnvironment('dart.vm.product');
}
