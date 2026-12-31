import 'dart:async';

import 'package:ndk/domain_layer/usecases/requests/persist_event_stream.dart';
import 'package:ndk/ndk.dart';
import 'package:test/test.dart';

/// Works off one operation at a time, as a database does.
class _QueueingCache extends MemCacheManager {
  int operations = 0;
  Future<void> _last = Future.value();

  /// Operations that one of them starts itself are part of it.
  Future<T> _next<T>(Future<T> Function() operation) {
    if (Zone.current[this] == true) return operation();
    final result = _last.then((_) async {
      await Future<void>.delayed(Duration.zero);
      operations++;
      return runZoned(operation, zoneValues: {this: true});
    });
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  @override
  Future<bool> saveEventIfAbsent(Nip01Event event) =>
      _next(() => super.saveEventIfAbsent(event));

  @override
  Future<void> addEventSources({
    required String eventId,
    required Iterable<String> relayUrls,
  }) => _next(
    () => super.addEventSources(eventId: eventId, relayUrls: relayUrls),
  );

  @override
  Future<List<Nip01Event>> loadEvents({
    List<String>? ids,
    List<String>? pubKeys,
    List<int>? kinds,
    Map<String, List<String>>? tags,
    int? since,
    int? until,
    String? search,
    int? limit,
  }) => _next(() => super.loadEvents(ids: ids, limit: limit));
}

void main() {
  test('passes on the first of many events before saving the rest', () async {
    const count = 500;
    final cache = _QueueingCache();
    int? operationsBeforeFirst;

    final ids = <String>{};
    final saved = PersistEventStream(
      verifiedStreamInput: Stream.fromIterable([
        for (var i = 0; i < count; i++)
          Nip01Event(
            pubKey: 'a' * 64,
            kind: 1,
            tags: const [],
            content: 'post $i',
            createdAt: 1700000000 + i,
            sources: const ['wss://relay.example'],
          ),
      ]),
      eventStore: cache,
    )();
    await for (final event in saved) {
      operationsBeforeFirst ??= cache.operations;
      ids.add(event.id);
    }

    expect(operationsBeforeFirst, lessThan(count ~/ 10));
    expect(ids, hasLength(count));
    expect(cache.operations, 3 * count);
  });
}
