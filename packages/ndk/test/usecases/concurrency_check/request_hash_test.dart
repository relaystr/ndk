import 'package:ndk/domain_layer/usecases/requests/concurrency_check.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:test/test.dart';

void main() {
  RequestState query(
    String id,
    List<Filter> filters, {
    int coverage = 2,
    RelaySet? relaySet,
    Duration? timeout,
  }) {
    return RequestState(
      NdkRequest.query(
        id,
        timeoutDuration: timeout,
        filters: filters,
        desiredCoverage: coverage,
        relaySet: relaySet,
      ),
    );
  }

  RelaySet relaySet(
    Map<String, List<String>> pubkeysByRelay, {
    RelayDirection direction = RelayDirection.outbox,
  }) => RelaySet(
    name: 'feed',
    pubKey: 'me',
    direction: direction,
    relaysMap: {
      for (final MapEntry(key: url, value: pubkeys) in pubkeysByRelay.entries)
        url: [
          for (final pubkey in pubkeys)
            PubkeyMapping(pubKey: pubkey, rwMarker: ReadWriteMarker.readWrite),
        ],
    },
  );

  group('request hashing', () {
    late ConcurrencyCheck concurrencyCheck;

    setUp(() {
      concurrencyCheck = ConcurrencyCheck(GlobalState());
    });

    test('dedups filters whose lists differ only in order', () {
      final first = query('1', [
        Filter(authors: ['a', 'b'], kinds: [1, 7]),
      ]);
      final second = query('2', [
        Filter(authors: ['b', 'a'], kinds: [7, 1]),
      ]);

      expect(concurrencyCheck.check(first), false);
      expect(concurrencyCheck.check(second), true);
    });

    test('dedups tags whose values or keys differ only in order', () {
      final first = query('1', [
        Filter(pTags: ['a', 'b'], eTags: ['c']),
      ]);
      final second = query('2', [
        Filter(eTags: ['c'], pTags: ['b', 'a']),
      ]);

      expect(concurrencyCheck.check(first), false);
      expect(concurrencyCheck.check(second), true);
    });

    test('dedups requests whose filters differ only in order', () {
      final first = query('1', [
        Filter(authors: ['a']),
        Filter(authors: ['b']),
      ]);
      final second = query('2', [
        Filter(authors: ['b']),
        Filter(authors: ['a']),
      ]);

      expect(concurrencyCheck.check(first), false);
      expect(concurrencyCheck.check(second), true);
    });

    test('keeps requests with different timeouts apart', () {
      final filters = [
        Filter(authors: ['a']),
      ];
      final short = query('1', filters, timeout: const Duration(seconds: 1));
      final long = query('2', filters, timeout: const Duration(seconds: 30));
      final again = query('3', filters, timeout: const Duration(seconds: 30));

      expect(concurrencyCheck.check(short), false);
      expect(concurrencyCheck.check(long), false);
      expect(concurrencyCheck.check(again), true);
    });

    test('keeps different filters apart', () {
      final first = query('1', [
        Filter(authors: ['a', 'b']),
      ]);
      final second = query('2', [
        Filter(authors: ['a', 'c']),
      ]);

      expect(concurrencyCheck.check(first), false);
      expect(concurrencyCheck.check(second), false);
    });

    test('keeps requests apart that are routed differently', () {
      final filters = [
        Filter(authors: ['a']),
      ];
      final policy = SimpleRoutingPolicy(defaultRelays: const ['wss://a.test']);
      final other = SimpleRoutingPolicy(defaultRelays: const ['wss://a.test']);
      bool isServed(String id, RequestRoutingPolicy? policy) =>
          concurrencyCheck.check(query(id, filters), routingPolicy: policy);

      expect(isServed('1', null), isFalse);
      expect(isServed('2', policy), isFalse);
      expect(isServed('3', other), isFalse);
      expect(isServed('4', policy), isTrue);
    });

    test('keeps requests for a different coverage apart', () {
      final filters = [
        Filter(authors: ['a']),
      ];
      expect(concurrencyCheck.check(query('1', filters)), isFalse);
      expect(concurrencyCheck.check(query('2', filters, coverage: 3)), isFalse);
    });

    test('compares what a relay set maps, not only its name and relays', () {
      final filters = [
        Filter(authors: ['a', 'b']),
      ];
      bool isServed(String id, RelaySet set) =>
          concurrencyCheck.check(query(id, filters, relaySet: set));

      expect(
        isServed(
          '1',
          relaySet({
            'wss://1.test': ['a'],
            'wss://2.test': ['b'],
          }),
        ),
        isFalse,
      );
      expect(
        isServed(
          '2',
          relaySet({
            'wss://1.test': ['b'],
            'wss://2.test': ['a'],
          }),
        ),
        isFalse,
      );
      expect(
        isServed(
          '3',
          relaySet({
            'wss://2.test': ['b'],
            'wss://1.test': ['a'],
          }),
        ),
        isTrue,
      );
      expect(
        isServed(
          '4',
          relaySet({
            'wss://1.test': ['a'],
            'wss://2.test': ['b'],
          }, direction: RelayDirection.inbox),
        ),
        isFalse,
      );
    });
  });
}
