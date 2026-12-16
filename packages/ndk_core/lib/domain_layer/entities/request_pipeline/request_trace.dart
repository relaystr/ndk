/// Immutable trace entry (append-only observability).
class TraceEntry {
  final DateTime at;
  final String stage;
  final String type;
  final Map<String, Object?> data;

  TraceEntry({
    DateTime? at,
    required this.stage,
    required this.type,
    this.data = const {},
  }) : at = at ?? DateTime.now();

  @override
  String toString() => 'TraceEntry($stage.$type $data)';
}

/// Append-only trace log.
class RequestTrace {
  final List<TraceEntry> _entries = <TraceEntry>[];
  List<TraceEntry> get entries => List.unmodifiable(_entries);

  void add(String stage, String type, [Map<String, Object?> data = const {}]) {
    _entries.add(TraceEntry(stage: stage, type: type, data: data));
  }
}
