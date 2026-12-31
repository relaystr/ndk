import 'dart:async';

import 'package:ndk/domain_layer/usecases/gossip/gossip_request_routing_policy.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:test/test.dart';

import 'gossip_fixtures.dart';

const _fallback = 'wss://fallback.test';
const _a = 'wss://a.test';
const _b = 'wss://b.test';
const _c = 'wss://c.test';
const _d = 'wss://d.test';

Nip01Event _writes(String pubkey, List<String> relays) => relayList(pubkey, [
  for (final relay in relays) ['r', relay, 'write'],
]);

class _Request {
  final RequestDescriptor descriptor;
  final _inputs = StreamController<PlanningInput>();
  late final StreamIterator<PlanningOutput> _outputs;

  _Request(GossipRequestRoutingPolicy policy, this.descriptor) {
    _outputs = StreamIterator(policy.route(_inputs.stream));
    addTearDown(_outputs.cancel);
  }

  Future<PlanningOutput> _answerTo(PlanningInput input) async {
    _inputs.add(input);
    await _outputs.moveNext();
    return _outputs.current;
  }

  Future<ExecutionPlan> plan() async {
    final output = await _answerTo(
      InitialPlanningInput(
        request: descriptor,
        cache: const CacheLookupResult(hits: []),
        trace: RequestTrace(),
      ),
    );
    return (output as PlanProduced).plan;
  }

  Future<ExecutionPlan?> fail(ExecutionPlan plan, String relayUrl) async {
    final failed = plan.subrequests.singleWhere(
      (subrequest) => subrequest.targetRelay == relayUrl,
    );
    final output = await _answerTo(
      ReplanPlanningInput(
        request: descriptor,
        trace: RequestTrace(),
        replan: ReplanRequest(
          requestId: descriptor.requestId,
          fromPlanVersion: plan.planVersion,
          reason: 'closed',
          subrequestIndex: failed.index,
          relayUrl: relayUrl,
        ),
      ),
    );
    return output is PlanProduced ? output.plan : null;
  }
}

void main() {
  RequestDescriptor descriptor(
    List<Filter> filters, {
    RequestKind kind = RequestKind.query,
    List<String>? explicitRelays,
    List<String>? hintedRelays,
    RelaySet? relaySet,
    int coverage = 1,
    Duration? timeout,
  }) => RequestDescriptor(
    requestId: 'r1',
    name: null,
    kind: kind,
    filters: filters,
    explicitRelays: explicitRelays,
    hintedRelays: hintedRelays,
    relaySet: relaySet,
    cacheRead: false,
    cacheWrite: false,
    closeOnEOSE: true,
    timeoutDuration: timeout,
    desiredCoverage: coverage,
    auth: null,
  );

  _Request request(
    MemoryGossip context,
    RequestDescriptor descriptor, {
    int maxRelays = 50,
  }) => _Request(
    GossipRequestRoutingPolicy(context: context, maxRelays: maxRelays),
    descriptor,
  );

  Map<String, List<Map<String, dynamic>>> targets(ExecutionPlan? plan) => {
    for (final subrequest in plan?.subrequests ?? const <PlannedSubrequest>[])
      subrequest.targetRelay: [
        for (final filter in subrequest.filters) filter.toMap(),
      ],
  };

  Map<String, dynamic> by(List<String> authors) => {'authors': authors};

  MemoryGossip network() => MemoryGossip(
    lists: [
      _writes(alice, [_a, _b, _c]),
      relayList(bob, [
        ['r', _b, 'write'],
        ['r', _d, 'read'],
      ]),
    ],
  );

  test('every relay is only asked for the users it is picked for', () async {
    final plan = await request(
      network(),
      descriptor([
        Filter(authors: [alice, bob, carol]),
        Filter(pTags: [bob]),
        Filter(kinds: [1], limit: 1),
      ], coverage: 2),
    ).plan();

    expect(targets(plan), {
      _b: [
        by([alice, bob]),
      ],
      _a: [
        by([alice]),
      ],
      _d: [
        {
          '#p': [bob],
        },
      ],
      _fallback: [
        by([carol]),
        {
          'kinds': [1],
          'limit': 1,
        },
      ],
    });
    expect(plan.subrequests.map((s) => (s.index, s.total)), [
      for (var index = 1; index <= 4; index++) (index, 4),
    ]);
  });

  test('named relays and relay sets are used without a lookup', () async {
    final context = network();
    final filter = Filter(authors: [alice]);
    final named = await request(
      context,
      descriptor([filter], explicitRelays: ['wss://named.test']),
    ).plan();
    expect(targets(named).keys, ['wss://named.test']);

    final set = await request(
      context,
      descriptor(
        [filter],
        relaySet: RelaySet(
          name: 'set',
          pubKey: alice,
          direction: RelayDirection.outbox,
          relaysMap: {
            'wss://set.test': [
              PubkeyMapping(pubKey: alice, rwMarker: ReadWriteMarker.readWrite),
            ],
          },
        ),
      ),
    ).plan();
    expect(targets(set).keys, ['wss://set.test']);
    expect(context.lists.loaded, isEmpty);
  });

  test('hinted relays stand in for the fallback', () async {
    final plan = await request(
      network(),
      descriptor(
        [
          Filter(ids: [key(1)]),
        ],
        hintedRelays: ['wss://hint.test/', 'junk'],
      ),
    ).plan();
    expect(targets(plan).keys, ['wss://hint.test']);
  });

  test('the limit holds, those left out are asked from the fallback', () async {
    final context = MemoryGossip(
      lists: [
        for (var n = 1; n <= 9; n++) _writes(key(n), ['wss://r$n.test']),
      ],
    );
    final plan = await request(
      context,
      descriptor([
        Filter(authors: [for (var n = 1; n <= 9; n++) key(n)]),
      ]),
      maxRelays: 3,
    ).plan();
    expect(plan.subrequests, hasLength(4));
    expect(plan.subrequests.last.targetRelay, _fallback);
    expect(plan.subrequests.last.filters.single.authors, hasLength(6));
  });

  test('a relay already picked is used again beyond the limit', () async {
    final context = MemoryGossip(
      lists: [
        _writes(alice, [_a]),
        relayList(carol, [
          ['r', _a, 'read'],
        ]),
      ],
    );
    final plan = await request(
      context,
      descriptor([
        Filter(authors: [alice]),
        Filter(pTags: [carol]),
      ]),
      maxRelays: 1,
    ).plan();
    expect(targets(plan).keys, [_a]);
  });

  test('a lookup that hangs costs at most half of the timeout', () async {
    final elapsed = Stopwatch()..start();
    final plan = await request(
      network()..lists.hangs = true,
      descriptor([
        Filter(authors: [alice]),
      ], timeout: const Duration(milliseconds: 200)),
    ).plan();
    expect(elapsed.elapsedMilliseconds, inInclusiveRange(90, 1000));
    expect(targets(plan).keys, [_fallback]);
  });

  test('without any relay the plan is empty', () async {
    final plan = await request(
      MemoryGossip(fallbackRelays: const []),
      descriptor([Filter()]),
    ).plan();
    expect(plan.subrequests, isEmpty);
  });

  group('after a failure', () {
    test('only what the relay leaves uncovered is replaced', () async {
      final asked = request(
        network(),
        descriptor([
          Filter(authors: [alice, bob], kinds: [1]),
          Filter(pTags: [bob]),
        ], kind: RequestKind.subscription),
      );
      final plan = await asked.plan();
      expect(targets(plan).keys, unorderedEquals([_b, _d]));

      final second = await asked.fail(plan, _b);
      expect(targets(second), {
        _a: [
          {
            'authors': [alice],
            'kinds': [1],
          },
        ],
        _fallback: [
          {
            'authors': [bob],
            'kinds': [1],
          },
        ],
      });
      expect(second?.followUpTo?.fromPlanVersion, plan.planVersion);
      expect(
        second?.completionContract.overall,
        OverallDoneCriteria.explicitTerminalOnly,
      );

      final third = await asked.fail(second!, _a);
      expect(targets(third).keys, [_c]);
      final fourth = await asked.fail(third!, _c);
      expect(targets(fourth), {
        _fallback: [
          {
            'authors': [alice],
            'kinds': [1],
          },
        ],
      });
      expect(await asked.fail(fourth!, _fallback), isNull);
    });

    test('several failures of one plan get relays of their own', () async {
      final asked = request(
        network(),
        descriptor([
          Filter(authors: [alice]),
        ], coverage: 2),
      );
      final plan = await asked.plan();
      expect(targets(plan).keys, [_a, _b]);
      expect(targets(await asked.fail(plan, _a)).keys, [_c]);
      expect(await asked.fail(plan, _b), isNull);
    });

    test('an unknown plan or subrequest is not replaced', () async {
      final asked = request(
        network(),
        descriptor([
          Filter(authors: [alice]),
        ]),
      );
      final plan = await asked.plan();
      final foreign = ExecutionPlan(
        planVersion: 'other',
        requestId: plan.requestId,
        subrequests: plan.subrequests,
        completionContract: plan.completionContract,
      );
      expect(await asked.fail(foreign, _a), isNull);
    });

    test('replacements count toward the limit', () async {
      final asked = request(
        network(),
        descriptor([
          Filter(authors: [alice]),
        ]),
        maxRelays: 1,
      );
      final plan = await asked.plan();
      expect(targets(await asked.fail(plan, _a)).keys, [_fallback]);
    });
  });
}
