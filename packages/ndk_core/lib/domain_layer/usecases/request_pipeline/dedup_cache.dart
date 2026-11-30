import '../../entities/nip_01_event.dart';
import '../../entities/request_pipeline/request_pipeline_entities.dart';

/// Final delivery gate: suppress duplicates across cache/network sources.
class RequestDedupCache {
  final bool reEmitOnAdditionalSource;
  final Set<String> _seen = <String>{};
  final Map<String, Set<String>> _provenanceById = <String, Set<String>>{};
  bool _closed = false;

  RequestDedupCache({this.reEmitOnAdditionalSource = false});

  /// Returns deliverable event(s) if it should be emitted now, else empty.
  List<DeliverableEvent> accept(Nip01Event event, EventProvenance provenance) {
    if (_closed) return const [];
    final sources = _provenanceById.putIfAbsent(event.id, () => <String>{});
    final isNewSource = sources.add(provenance.source);
    final first = _seen.add(event.id);

    if (first) {
      return [DeliverableEvent(event: event, provenance: provenance)];
    }

    if (reEmitOnAdditionalSource && isNewSource) {
      // Policy: re-emit full event on additional sighting when enabled.
      return [DeliverableEvent(event: event, provenance: provenance)];
    }

    return const [];
  }

  void close() {
    _closed = true;
  }
}
