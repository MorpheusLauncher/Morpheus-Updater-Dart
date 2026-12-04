class UpdaterException implements Exception {
  const UpdaterException(this.message);

  final String message;

  @override
  String toString() => message;
}
