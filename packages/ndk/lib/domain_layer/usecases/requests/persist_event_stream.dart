import 'package:rxdart/rxdart.dart';

import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

import '../../../shared/helpers/bounded_lru_set.dart';
import '../../repositories/stores/event_store.dart';

/// Saves the verified events of one request and passes on those the cache
/// shows, which leaves out deleted and replaced ones.
///
/// An event several relays deliver is saved once, with every relay as a source.
class PersistEventStream {
  static const int _persistedEventIdsMaxSize = 20000;

  /// A cache backed by a database works off one operation at a time, and an
  /// event takes several. Starting all events at once would hold back the first
  /// one until nearly every other is saved.
  static const int _maxConcurrent = 8;

  final Stream<Nip01Event> verifiedStreamInput;
  final EventStore eventStore;

  final BoundedLruSet<String> _persistedEventIds = BoundedLruSet<String>(
    maxSize: _persistedEventIdsMaxSize,
  );
  final Map<String, Future<void>> _persistenceInFlight = {};

  PersistEventStream({
    required this.verifiedStreamInput,
    required this.eventStore,
  });

  Stream<Nip01Event> call() => verifiedStreamInput
      .flatMap(
        (event) => Stream.fromFuture(_persistAndFilterVisible(event)),
        maxConcurrent: _maxConcurrent,
      )
      .whereType<Nip01Event>()
      .shareReplay(maxSize: 1);

  /// Ephemeral events (NIP-01 kinds 20000-29999) pass through without being
  /// saved: relays don't store them either, and the cache would grow without
  /// bounds. Those created locally don't come through here and stay cached for
  /// local-first delivery and retries.
  Future<Nip01Event?> _persistAndFilterVisible(Nip01Event event) async {
    if (EventKindClassification.isEphemeralKind(event.kind)) {
      return event;
    }

    final existingPersistence = _persistenceInFlight[event.id];
    if (existingPersistence != null) {
      await existingPersistence;
    } else if (_persistedEventIds.add(event.id)) {
      final persistence = Future<void>.sync(() async {
        await eventStore.saveEventIfAbsent(event);
      });
      _persistenceInFlight[event.id] = persistence;
      try {
        await persistence;
      } catch (_) {
        _persistedEventIds.remove(event.id);
        rethrow;
      } finally {
        if (identical(_persistenceInFlight[event.id], persistence)) {
          _persistenceInFlight.remove(event.id);
        }
      }
    }
    // ignore: deprecated_member_use
    if (event.sources.isNotEmpty) {
      await eventStore.addEventSources(
        eventId: event.id,
        // ignore: deprecated_member_use
        relayUrls: event.sources.toSet(),
      );
    }

    if (event.kind == 5) {
      return event;
    }

    final visible = await eventStore.loadEvents(ids: [event.id], limit: 1);

    return visible.any((candidate) => candidate.id == event.id) ? event : null;
  }
}
