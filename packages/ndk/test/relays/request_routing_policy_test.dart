import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../mocks/mock_event_verifier.dart';
import '../mocks/mock_relay.dart';

class _FixedPolicy extends RequestRoutingPolicy {
  final String relay;
  final List<RequestDescriptor> asked = [];

  _FixedPolicy(this.relay);

  @override
  Stream<PlanningOutput> route(Stream<PlanningInput> inputs) =>
      inputs.map((input) {
        asked.add(input.request);
        return switch (input) {
          InitialPlanningInput(:final request) => PlanProduced(
            ExecutionPlan(
              planVersion: '${request.requestId}:v1:initial',
              requestId: request.requestId,
              subrequests: [
                PlannedSubrequest(
                  index: 1,
                  total: 1,
                  targetRelay: relay,
                  filters: request.filters,
                ),
              ],
              completionContract: request.isSubscription
                  ? CompletionContract.subscriptionDefault()
                  : CompletionContract.queryDefault(),
            ),
          ),
          ReplanPlanningInput(:final replan) => PlanNotProduced(replan),
        };
      });
}

void main() {
  final author = Bip340.generatePrivateKey();
  late MockRelay bootstrap;
  late MockRelay chosen;
  late MockRelay other;

  setUp(() async {
    final note = Nip01Event(
      pubKey: author.publicKey,
      kind: 1,
      tags: const [],
      content: 'note',
    );
    bootstrap = MockRelay(name: 'bootstrap');
    chosen = MockRelay(name: 'chosen');
    other = MockRelay(name: 'other');
    for (final relay in [bootstrap, chosen, other]) {
      await relay.startServer(textNotes: {author: note});
      addTearDown(relay.stopServer);
    }
  });

  Ndk ndkWith(RequestRoutingPolicy? policy) {
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: MemCacheManager(),
        bootstrapRelays: [bootstrap.url],
        useRequestPipeline: true,
        requestRoutingPolicy: policy,
      ),
    );
    addTearDown(ndk.destroy);
    return ndk;
  }

  final filter = Filter(authors: [author.publicKey], kinds: [1]);

  List<int> requests() => [
    for (final relay in [bootstrap, chosen, other])
      relay.requestedFilters.length,
  ];

  test('the configured policy routes queries and subscriptions', () async {
    final ndk = ndkWith(_FixedPolicy(chosen.url));

    final notes = await ndk.requests
        .query(filter: filter, cacheRead: false)
        .future;
    final subscribed = await ndk.requests
        .subscription(filter: filter)
        .stream
        .first;

    expect(notes.single.content, 'note');
    expect(subscribed.content, 'note');
    expect(requests(), [0, 2, 0]);
  });

  test('without a policy requests go to the bootstrap relays', () async {
    final ndk = ndkWith(null);
    await ndk.requests.query(filter: filter).future;
    expect(requests(), [1, 0, 0]);
  });

  test('the policy of a request wins over the configured one', () async {
    final configured = _FixedPolicy(chosen.url);
    final ndk = ndkWith(configured);
    final own = _FixedPolicy(other.url);

    await ndk.requests.query(filter: filter, routingPolicy: own).future;
    await ndk.requests
        .subscription(filter: filter, routingPolicy: own)
        .stream
        .first;

    expect(requests(), [0, 0, 2]);
    expect(configured.asked, isEmpty);
  });

  test('named relays and relay sets are never put to a policy', () async {
    final configured = _FixedPolicy(chosen.url);
    final own = _FixedPolicy(chosen.url);
    final ndk = ndkWith(configured);

    await ndk.requests
        .query(filter: filter, explicitRelays: [other.url], routingPolicy: own)
        .future;
    await ndk.requests
        .query(
          filter: filter,
          cacheRead: false,
          routingPolicy: own,
          relaySet: RelaySet(
            name: 'set',
            pubKey: author.publicKey,
            direction: RelayDirection.outbox,
            relaysMap: {
              other.url: [
                PubkeyMapping(
                  pubKey: author.publicKey,
                  rwMarker: ReadWriteMarker.readWrite,
                ),
              ],
            },
          ),
        )
        .future;
    await ndk.requests
        .query(
          filter: filter,
          cacheRead: false,
          explicitRelays: const [],
          routingPolicy: own,
        )
        .future;

    expect(requests(), [1, 0, 2]);
    expect(configured.asked, isEmpty);
    expect(own.asked, isEmpty);
  });

  test(
    'a paginated query starts with the policy, then stays per relay',
    () async {
      final policy = _FixedPolicy(chosen.url);
      final ndk = ndkWith(null);

      await ndk.requests
          .query(
            filter: filter,
            cacheRead: false,
            paginate: true,
            routingPolicy: policy,
          )
          .future;

      expect(policy.asked, hasLength(1));
      expect(bootstrap.requestedFilters, isEmpty);
      expect(chosen.requestedFilters.length, greaterThan(1));
      expect(chosen.requestedFilters.last.single.until, isNotNull);
    },
  );
}
