import 'dart:async';

import '../../entities/filter.dart';
import '../../entities/nip_01_event.dart';
import 'request_pipeline_models.dart';

/// Abstraction over local cache lookup to keep pipeline testable.
abstract class RequestCacheReader {
  Future<List<Nip01Event>> findMatching(Filter filter);
}

/// Cache stage: streams local matches to dedup and reports a single
/// [CacheLookupCompletedEvent] to routing (no network I/O).
class CacheStage {
  final RequestCacheReader? reader;

  const CacheStage({this.reader});

  Stream<CacheStageEvent> watch({
    required RequestDescriptor request,
    required RequestTrace trace,
  }) async* {
    if (!request.cacheRead || reader == null) {
      trace.add('cache', 'CacheLookupSkipped', {
        'cacheRead': request.cacheRead,
        'hasReader': reader != null,
      });
      yield const CacheLookupCompletedEvent(CacheLookupResult(hits: []));
      return;
    }

    final hits = <Nip01Event>[];
    final seenIds = <String>{};

    for (final filter in request.filters) {
      final found = await reader!.findMatching(filter);
      for (final e in found) {
        if (!seenIds.add(e.id)) continue;
        hits.add(e);
        yield CacheHitEvent(
          event: e,
          provenance: const EventProvenance(source: 'cache'),
        );
      }
    }

    trace.add('cache', 'CacheLookupRecorded', {'hitCount': hits.length});
    yield CacheLookupCompletedEvent(CacheLookupResult(hits: hits));
  }

  /// Compatibility helper for callers that do not need the cache stream.
  Future<CacheLookupResult> lookup({
    required RequestDescriptor request,
    required RequestTrace trace,
    required void Function(Nip01Event event, EventProvenance provenance)
    onHit,
  }) async {
    CacheLookupResult? result;
    await for (final event in watch(request: request, trace: trace)) {
      if (event is CacheHitEvent) {
        onHit(event.event, event.provenance);
      } else if (event is CacheLookupCompletedEvent) {
        result = event.result;
      }
    }
    return result ?? const CacheLookupResult(hits: []);
  }
}
