import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

import '../../repositories/stores/event_store.dart';
import 'relay_directory.dart';

/// Presents [EventStore] as the store of the relay directory.
class EventStoreRelayLists implements RelayListStore {
  final EventStore _eventStore;

  /// Creates the adapter.
  EventStoreRelayLists(this._eventStore);

  @override
  Future<List<Nip01Event>> load(Set<String> pubkeys, List<int> kinds) =>
      _eventStore.loadEvents(pubKeys: pubkeys.toList(), kinds: kinds);

  @override
  Future<void> save(List<Nip01Event> events) => _eventStore.saveEvents(events);
}
