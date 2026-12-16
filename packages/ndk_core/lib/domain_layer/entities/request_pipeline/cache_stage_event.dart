import '../nip_01_event.dart';
import 'cache_lookup_result.dart';
import 'event_provenance.dart';

/// Stream events emitted by the cache stage.
sealed class CacheStageEvent {
  const CacheStageEvent();
}

class CacheHitEvent extends CacheStageEvent {
  final Nip01Event event;
  final EventProvenance provenance;

  const CacheHitEvent({required this.event, required this.provenance});
}

class CacheLookupCompletedEvent extends CacheStageEvent {
  final CacheLookupResult result;

  const CacheLookupCompletedEvent(this.result);
}
