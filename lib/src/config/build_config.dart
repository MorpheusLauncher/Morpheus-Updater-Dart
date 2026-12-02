enum ReleaseChannel {
  stable(key: 'stable', label: 'Stable', downloadPath: ''),
  beta(key: 'beta', label: 'Beta', downloadPath: '/beta');

  const ReleaseChannel({required this.key, required this.label, required this.downloadPath});

  final String key;
  final String label;
  final String downloadPath;
}

abstract final class BuildConfig {
  static const ReleaseChannel channel = bool.fromEnvironment('MORPHEUS_BETA', defaultValue: true) ? ReleaseChannel.beta : ReleaseChannel.stable;
  static const bool isCompiled = bool.fromEnvironment('dart.vm.product');
}
