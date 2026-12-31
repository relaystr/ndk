import 'dart:async';

import 'package:ndk/domain_layer/usecases/gossip/broadcast_audience.dart';
import 'package:ndk/domain_layer/usecases/gossip/gossip_broadcast_routing_policy.dart';
import 'package:ndk/ndk.dart';
import 'package:test/test.dart';

import 'gossip_fixtures.dart';

const _fallback = 'wss://fallback.test';
const _indexer = 'wss://indexer.test';

Nip01Event _event(int kind, List<List<String>> tags) => Nip01Event(
  pubKey: alice,
  kind: kind,
  tags: tags,
  content: '',
  createdAt: 1700000000,
);

Nip01Event _noteTo(List<String> pubkeys) => _event(1, [
  for (final pubkey in pubkeys) ['p', pubkey],
]);

Nip01Event _writes(String pubkey, List<String> relays) => relayList(pubkey, [
  for (final relay in relays) ['r', relay, 'write'],
]);

Nip01Event _reads(String pubkey, List<String> relays) => relayList(pubkey, [
  for (final relay in relays) ['r', relay, 'read'],
]);

BroadcastTargetReason _outbox(String pubkey) =>
    BroadcastTargetReason(BroadcastTargetRole.outbox, pubkey: pubkey);
BroadcastTargetReason _inbox(String pubkey) =>
    BroadcastTargetReason(BroadcastTargetRole.inbox, pubkey: pubkey);
const _configured = BroadcastTargetReason(BroadcastTargetRole.configured);

void main() {
  GossipBroadcastRoutingPolicy policyOn(
    MemoryGossip context, {
    int maxInboxRelays = 5,
    int maxTargets = 50,
    int maxRecipients = 50,
    Duration lookupTimeout = const Duration(seconds: 4),
    bool useInferredRelays = false,
  }) => GossipBroadcastRoutingPolicy(
    context: context,
    audienceResolver: AudienceResolver(
      context: context,
      maxRecipients: maxRecipients,
    ),
    maxInboxRelays: maxInboxRelays,
    maxTargets: maxTargets,
    lookupTimeout: lookupTimeout,
    useInferredRelays: useInferredRelays,
  );

  InitialBroadcastPlanningInput inputFor(
    Nip01Event event, {
    List<String>? explicitRelays,
    Duration? timeout,
  }) => InitialBroadcastPlanningInput(
    broadcast: BroadcastDescriptor(
      broadcastId: 'b1',
      event: event,
      explicitRelays: explicitRelays,
      timeout: timeout,
    ),
    trace: RequestTrace(),
  );

  Future<BroadcastPlan> planOf(
    GossipBroadcastRoutingPolicy policy,
    InitialBroadcastPlanningInput input,
  ) async {
    final output = await policy.route(Stream.value(input)).single;
    return (output as BroadcastPlanProduced).plan;
  }

  Map<String, Set<BroadcastTargetReason>> reasonsIn(BroadcastPlan plan) =>
      plan.targets.map((url, target) => MapEntry(url, target.reasons));

  test('shared relays are one target with every reason', () async {
    final plan = await planOf(
      policyOn(
        MemoryGossip(
          lists: [
            _writes(alice, ['wss://a.test', 'wss://b.test']),
            _reads(bob, ['wss://b.test/', 'wss://c.test']),
            _reads(carol, ['wss://c.test', 'wss://d.test']),
          ],
        ),
      ),
      inputFor(_noteTo([bob, carol])),
    );

    expect(plan.origin, BroadcastPlanOrigin.gossip);
    expect(reasonsIn(plan), {
      'wss://a.test': {_outbox(alice)},
      'wss://b.test': {_outbox(alice), _inbox(bob)},
      'wss://c.test': {_inbox(bob), _inbox(carol)},
      'wss://d.test': {_inbox(carol)},
    });
    expect(plan.unresolvedRecipients, isEmpty);
  });

  test('recipients without usable inboxes are reported, not guessed', () async {
    final plan = await planOf(
      policyOn(
        MemoryGossip(
          lists: [
            _writes(alice, ['wss://a.test']),
            _writes(bob, ['wss://bobs-outbox.test']),
          ],
        ),
      ),
      inputFor(
        _event(1, [
          ['p', bob, 'wss://hint.test'],
          ['p', carol],
        ]),
      ),
    );

    expect(plan.targets.keys, ['wss://a.test']);
    expect(plan.unresolvedRecipients, {bob, carol});
  });

  test('hints are tried on request, and marked as inferred', () async {
    final plan = await planOf(
      policyOn(
        MemoryGossip(
          lists: [
            _writes(alice, ['wss://a.test']),
            _reads(carol, ['wss://c.test']),
          ],
        ),
        useInferredRelays: true,
      ),
      inputFor(
        _event(1, [
          ['p', bob, 'wss://hint.test'],
          ['p', carol, 'wss://ignored-hint.test'],
        ]),
      ),
    );

    expect(reasonsIn(plan), {
      'wss://a.test': {_outbox(alice)},
      'wss://c.test': {_inbox(carol)},
      'wss://hint.test': {
        BroadcastTargetReason(BroadcastTargetRole.inferredInbox, pubkey: bob),
      },
    });
    expect(plan.unresolvedRecipients, {bob});
  });

  test('an author without outboxes publishes to the fallback', () async {
    final context = MemoryGossip(
      lists: [
        _reads(bob, ['wss://c.test']),
      ],
    );
    final plan = await planOf(policyOn(context), inputFor(_noteTo([bob])));
    expect(reasonsIn(plan), {
      _fallback: {_configured},
      'wss://c.test': {_inbox(bob)},
    });
  });

  test('named relays are used as they are, without any lookup', () async {
    for (final relays in [
      ['wss://named.test'],
      <String>[],
      ['not a url'],
    ]) {
      final context = MemoryGossip(
        lists: [
          _reads(bob, ['wss://c.test']),
        ],
      );
      final plan = await planOf(
        policyOn(context),
        inputFor(_noteTo([bob]), explicitRelays: relays),
      );
      expect(plan.origin, BroadcastPlanOrigin.explicit);
      expect(
        plan.targets.keys,
        relays.where((relay) => relay.startsWith('wss')),
      );
      expect(context.lists.loaded, isEmpty);
      expect(context.loadedIds, isEmpty);
    }
  });

  test('private events are routed as without gossip', () async {
    final context = MemoryGossip(
      lists: [
        _writes(alice, ['wss://a.test']),
        _reads(bob, ['wss://c.test']),
      ],
    );
    final plan = await planOf(
      policyOn(context),
      inputFor(
        _event(4, [
          ['p', bob],
        ]),
      ),
    );
    expect(plan.origin, BroadcastPlanOrigin.configured);
    expect(plan.targets.keys, [_fallback]);
    expect(context.lists.loaded, isEmpty);
  });

  test('a relay list also goes to indexers and the relays it names', () async {
    final plan = await planOf(
      policyOn(
        MemoryGossip(
          lists: [
            _writes(alice, ['wss://previous.test']),
          ],
          refused: {'wss://blocked.test'},
        ),
      ),
      inputFor(
        _event(10002, [
          ['r', 'wss://new.test/'],
          ['r', 'wss://reads.test', 'read'],
          ['r', 'wss://blocked.test'],
          ['r', 'junk'],
        ]),
      ),
    );
    expect(reasonsIn(plan), {
      _indexer: {_configured},
      'wss://new.test': {_outbox(alice)},
      'wss://previous.test': {_outbox(alice)},
    });
  });

  test('other events never go to an indexer', () async {
    for (final kind in [0, 1, 3, 10000]) {
      final plan = await planOf(
        policyOn(MemoryGossip()),
        inputFor(_event(kind, const [])),
      );
      expect(plan.targets.keys, [_fallback], reason: 'kind $kind');
    }
  });

  test('refused relays are no targets', () async {
    final plan = await planOf(
      policyOn(
        MemoryGossip(
          lists: [
            _writes(alice, ['wss://a.test', 'wss://no.test']),
            _reads(bob, ['wss://no.test']),
          ],
          refused: {'wss://no.test'},
        ),
      ),
      inputFor(_noteTo([bob])),
    );
    expect(plan.targets.keys, ['wss://a.test']);
    expect(plan.unresolvedRecipients, {bob});
  });

  test('limits hold, and what they leave out is reported', () async {
    final context = MemoryGossip(
      lists: [
        _writes(alice, ['wss://a.test']),
        for (var n = 1; n <= 10; n++)
          _reads(key(n), [
            for (var relay = 0; relay < 8; relay++) 'wss://r$n-$relay.test',
          ]),
      ],
    );
    final note = _noteTo([for (var n = 1; n <= 10; n++) key(n)]);

    final plan = await planOf(policyOn(context), inputFor(note));
    expect(plan.targets, hasLength(50));
    expect(plan.targets.keys.first, 'wss://a.test');
    expect(plan.leftOutRecipients, isEmpty);
    expect(plan.skipped, hasLength(31));
    expect(plan.skipped.map((skipped) => skipped.reason).toSet(), {
      BroadcastSkipReason.overLimit,
    });

    final tight = await planOf(
      policyOn(context, maxTargets: 4, maxRecipients: 8),
      inputFor(note),
    );
    expect(tight.targets, hasLength(4));
    expect(tight.leftOutRecipients, hasLength(7));
    expect(tight.leftOutRecipients, containsAll([key(9), key(10)]));
  });

  test('a lookup that hangs costs at most half of the timeout', () async {
    final context = MemoryGossip()
      ..eventsHang = true
      ..lists.hangs = true;
    final elapsed = Stopwatch()..start();
    final plan = await planOf(
      policyOn(context),
      inputFor(
        _event(1, [
          ['p', bob],
          ['e', key(1)],
        ]),
        timeout: const Duration(milliseconds: 200),
      ),
    );
    expect(elapsed.elapsedMilliseconds, inInclusiveRange(90, 1000));
    expect(plan.targets.keys, [_fallback]);
    expect(plan.unresolvedRecipients, {bob});
    expect(plan.unresolvedReferences, {key(1)});
  });

  test('cancelling ends a pending lookup', () async {
    final context = MemoryGossip()..lists.hangs = true;
    final inputs = StreamController<BroadcastPlanningInput>();
    final outputs = <BroadcastPlanningOutput>[];
    final routing = policyOn(context).route(inputs.stream).listen(outputs.add);
    inputs.add(inputFor(_noteTo([bob])));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    await routing.cancel().timeout(const Duration(seconds: 1));
    expect(inputs.hasListener, isFalse);
    expect(outputs, isEmpty);
  });

  group('after a failure', () {
    late MemoryGossip context;

    setUp(() {
      context = MemoryGossip(
        lists: [
          _writes(alice, ['wss://a.test']),
          _reads(bob, ['wss://1.test', 'wss://2.test', 'wss://3.test']),
          _reads(carol, ['wss://1.test', 'wss://2.test']),
        ],
      );
    });

    Future<List<BroadcastPlanningOutput>> fail(
      GossipBroadcastRoutingPolicy policy,
      Nip01Event event,
      List<String> failing, {
      Set<String> attempted = const {},
    }) async {
      final inputs = StreamController<BroadcastPlanningInput>();
      final outputs = StreamIterator(policy.route(inputs.stream));
      final initial = inputFor(event);
      inputs.add(initial);
      await outputs.moveNext();
      final plan = (outputs.current as BroadcastPlanProduced).plan;
      final answers = <BroadcastPlanningOutput>[];
      for (final url in failing) {
        inputs.add(
          FollowUpBroadcastPlanningInput(
            broadcast: initial.broadcast,
            trace: initial.trace,
            fromPlanVersion: plan.planVersion,
            failedTarget:
                plan.targets[url] ??
                BroadcastTarget(relayUrl: url, reasons: [_inbox(bob)]),
            outcome: const RelayPublishOutcome(RelayPublishStatus.rejected),
            attemptedRelays: {...plan.targets.keys, ...attempted},
          ),
        );
        await outputs.moveNext();
        answers.add(outputs.current);
      }
      await outputs.cancel();
      return answers;
    }

    test('the next inbox of those it served is tried', () async {
      final answers = await fail(
        policyOn(context, maxInboxRelays: 1),
        _noteTo([bob, carol]),
        ['wss://1.test', 'wss://2.test', 'wss://3.test'],
      );
      final [first, second, third] = answers;
      expect(reasonsIn((first as BroadcastPlanProduced).plan), {
        'wss://2.test': {_inbox(bob), _inbox(carol)},
      });
      expect(first.plan.planVersion, isNot(contains('initial')));
      expect(reasonsIn((second as BroadcastPlanProduced).plan), {
        'wss://3.test': {_inbox(bob)},
      });
      expect(third, isA<BroadcastPlanNotProduced>());
    });

    test('a replacement names everyone whose inbox it is', () async {
      final shared = MemoryGossip(
        lists: [
          _writes(alice, ['wss://a.test']),
          _reads(bob, ['wss://1.test', 'wss://2.test']),
          _reads(carol, ['wss://3.test', 'wss://2.test']),
        ],
      );
      final [replaced] = await fail(
        policyOn(shared, maxInboxRelays: 1),
        _noteTo([bob, carol]),
        ['wss://1.test'],
      );
      expect(reasonsIn((replaced as BroadcastPlanProduced).plan), {
        'wss://2.test': {_inbox(bob), _inbox(carol)},
      });
    });

    test('relays tried before are left alone', () async {
      final [answer] = await fail(
        policyOn(context, maxInboxRelays: 1),
        _noteTo([bob]),
        ['wss://1.test'],
        attempted: {'wss://2.test'},
      );
      expect((answer as BroadcastPlanProduced).plan.targets.keys, [
        'wss://3.test',
      ]);
    });

    test('there is no replacement for an outbox or beyond the limit', () async {
      final [outbox] = await fail(policyOn(context), _noteTo([bob]), [
        'wss://a.test',
      ]);
      expect(outbox, isA<BroadcastPlanNotProduced>());

      final [limited] = await fail(
        policyOn(context, maxInboxRelays: 1, maxTargets: 2),
        _noteTo([bob]),
        ['wss://1.test'],
      );
      expect(limited, isA<BroadcastPlanNotProduced>());
    });
  });
}
