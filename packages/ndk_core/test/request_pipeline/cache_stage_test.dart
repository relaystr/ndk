import 'dart:async';

import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/repositories/request_pipeline/request_cache_reader.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/cache_stage.dart';
import 'package:ndk_core/domain_layer/entities/request_pipeline/request_pipeline_entities.dart';
import 'package:test/test.dart';

Nip01Event _event(String content) =>
    Nip01Event(pubKey: 'a' * 64, kind: 1, tags: const [], content: content);

class _FakeReader implements RequestCacheReader {
  final Map<int, List<Nip01Event>> _byKind;

  _FakeReader(this._byKind);

  @override
  Future<List<Nip01Event>> findMatching(Filter filter) async {
    await Future<void>.delayed(Duration.zero);
    final kinds = filter.kinds;
    final kind = (kinds == null || kinds.isEmpty) ? null : kinds.first;
    return _byKind[kind] ?? const <Nip01Event>[];
  }
}

RequestDescriptor _request({
  required bool cacheRead,
  required List<Filter> filters,
}) => RequestDescriptor(
  requestId: 'r1',
  name: null,
  kind: RequestKind.query,
  filters: filters,
  explicitRelays: const ['wss://a'],
  hintedRelays: null,
  cacheRead: cacheRead,
  cacheWrite: false,
  closeOnEOSE: true,
  timeoutDuration: const Duration(seconds: 5),
  desiredCoverage: 1,
  auth: null,
);

void main() {
  test('watch streams hits then a single lookup-completed event', () async {
    final duplicate = _event('shared');
    final reader = _FakeReader({
      1: [duplicate, _event('one')],
      2: [duplicate, _event('two')],
    });
    final stage = CacheStage(reader: reader);
    final trace = RequestTrace();

    final events = await stage
        .watch(
          request: _request(
            cacheRead: true,
            filters: [
              Filter(kinds: const [1]),
              Filter(kinds: const [2]),
            ],
          ),
          trace: trace,
        )
        .toList();

    expect(events.length, 4); // 3 distinct hits + completion
    expect(events.take(3), everyElement(isA<CacheHitEvent>()));
    expect(events.last, isA<CacheLookupCompletedEvent>());
    expect(
      (events.last as CacheLookupCompletedEvent).result.hits.map((e) => e.id),
      events.take(3).map((e) => (e as CacheHitEvent).event.id),
    );
    expect(
      events.take(3).map((e) => (e as CacheHitEvent).provenance.source),
      everyElement(equals('cache')),
    );
    expect(trace.entries.any((e) => e.type == 'CacheLookupRecorded'), isTrue);
  });

  test('watch skips lookup when cacheRead is false', () async {
    final stage = CacheStage(reader: _FakeReader(const {}));
    final trace = RequestTrace();

    final events = await stage
        .watch(
          request: _request(
            cacheRead: false,
            filters: [
              Filter(kinds: const [1]),
            ],
          ),
          trace: trace,
        )
        .toList();

    expect(events, hasLength(1));
    expect(events.single, isA<CacheLookupCompletedEvent>());
    expect((events.single as CacheLookupCompletedEvent).result.hitCount, 0);
    expect(trace.entries.single.type, 'CacheLookupSkipped');
  });

  test(
    'lookup compatibility wrapper forwards hits and returns result',
    () async {
      final hit = _event('cached');
      final stage = CacheStage(
        reader: _FakeReader({
          1: [hit],
        }),
      );
      final delivered = <Nip01Event>[];

      final result = await stage.lookup(
        request: _request(
          cacheRead: true,
          filters: [
            Filter(kinds: const [1]),
          ],
        ),
        trace: RequestTrace(),
        onHit: (event, provenance) {
          expect(provenance.source, 'cache');
          delivered.add(event);
        },
      );

      expect(delivered.map((e) => e.id), [hit.id]);
      expect(result.hits.map((e) => e.id), [hit.id]);
    },
  );
}
