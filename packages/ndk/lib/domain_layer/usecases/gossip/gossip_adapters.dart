import 'package:ndk_core/domain_layer/entities/auth_policy.dart';
import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/relay_request_outcome.dart';
import 'package:rxdart/rxdart.dart';

import '../../repositories/stores/event_store.dart';
import '../requests/requests.dart';
import 'gossip_context.dart';
import 'relay_directory.dart';
import 'relay_discovery.dart';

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

/// Presents [EventStore] as the events gossip knows.
class EventStoreKnownEvents implements KnownEvents {
  final EventStore _eventStore;

  /// Creates the adapter.
  EventStoreKnownEvents(this._eventStore);

  @override
  Future<List<Nip01Event>> load(Set<String> ids) =>
      _eventStore.loadEvents(ids: ids.toList());
}

/// Presents [Requests] as the query port of relay discovery.
///
/// Queries name their relays, which keeps them away from any gossip routing.
/// Each relay gets its own, so that one that is slow to connect does not hold
/// up the others.
/// Unless told otherwise they never authenticate.
class RequestsRelayListQuery implements RelayListQuery {
  final Requests _requests;
  final AuthPolicy _auth;

  /// Creates the adapter.
  RequestsRelayListQuery(
    this._requests, {
    this._auth = const AuthPolicy.never(),
  });

  @override
  RelayListAnswer fetch({
    required List<String> pubkeys,
    required List<int> kinds,
    required Set<String> relays,
    required Duration timeout,
  }) {
    final responses = {
      for (final relay in relays)
        relay: _requests.query(
          name: 'relay-discovery',
          filter: Filter(
            authors: pubkeys,
            kinds: kinds,
            limit: pubkeys.length * kinds.length,
          ),
          explicitRelays: [relay],
          cacheRead: false,
          cacheWrite: false,
          timeout: timeout,
          auth: _auth,
        ),
    };
    return RelayListAnswer(
      events: MergeStream(responses.values.map((response) => response.stream)),
      isComplete: Future.wait([
        for (final MapEntry(key: relay, value: response) in responses.entries)
          response.relayOutcomesDone.then(
            (outcomes) => outcomes[relay]?.status == RelayRequestStatus.eose,
          ),
      ]).then((answered) => answered.every((isAnswered) => isAnswered)),
      cancel: () {
        for (final response in responses.values) {
          _requests.closeSubscription(response.requestId).ignore();
        }
      },
    );
  }
}
