import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/repositories/request_pipeline/request_cache_reader.dart';

import '../../repositories/stores/event_store.dart';

/// Adapts NDK's visible-event store to the request pipeline cache stage.
class EventStoreCacheReader implements RequestCacheReader {
  final EventStore _eventStore;

  const EventStoreCacheReader(this._eventStore);

  @override
  Future<List<Nip01Event>> findMatching(Filter filter) =>
      _eventStore.loadEvents(
        ids: filter.ids,
        pubKeys: filter.authors,
        kinds: filter.kinds,
        tags: filter.tags,
        since: filter.since,
        until: filter.until,
        search: filter.search,
        limit: filter.limit,
      );
}
