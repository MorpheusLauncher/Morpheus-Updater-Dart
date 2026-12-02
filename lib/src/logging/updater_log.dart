typedef LogSink = void Function(String line);

final class UpdaterLog {
  final _lines = <String>[];
  final _sinks = <LogSink>[];

  List<String> get lines => List.unmodifiable(_lines);

  void call(String message) {
    _lines.add(message);
    for (final sink in _sinks) {
      sink(message);
    }
  }

  void attach(LogSink sink) {
    _lines.forEach(sink);
    _sinks.add(sink);
  }
}
