import 'dart:async';

import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/collector.dart';
import 'package:ndk_core/domain_layer/entities/request_pipeline/request_pipeline_entities.dart';
import 'package:test/test.dart';

class _Harness {
  late final Collector collector;
  final outputs = <CollectorOutput>[];
  late final StreamSubscription<CollectorOutput> subscription;

  _Harness(RequestDescriptor request) {
    collector = Collector(request: request, trace: RequestTrace());
    subscription = collector.outputs.listen(outputs.add);
  }

  RequestTrace get trace => collector.trace;

  List<TerminalEvent> get terminals =>
      outputs.whereType<TerminalOutput>().map((o) => o.terminal).toList();

  List<CoordinatorDirective> get directives =>
      outputs.whereType<DirectiveOutput>().map((o) => o.directive).toList();

  List<ReplanRequest> get replans =>
      outputs.whereType<ReplanRequestedOutput>().map((o) => o.request).toList();

  List<DeliverableEvent> get delivered =>
      outputs.whereType<DeliverOutput>().map((o) => o.event).toList();

  Future<void> flush() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> close() async {
    await subscription.cancel();
    await collector.dispose();
  }
}

RequestDescriptor _query(String id) => RequestDescriptor(
  requestId: id,
  name: null,
  kind: RequestKind.query,
  filters: [
    Filter(kinds: const [1]),
  ],
  explicitRelays: const ['wss://a'],
  hintedRelays: null,
  cacheRead: false,
  cacheWrite: false,
  closeOnEOSE: true,
  timeoutDuration: const Duration(seconds: 5),
  desiredCoverage: 1,
  auth: null,
);

ExecutionPlan _plan({
  required String reqId,
  required String version,
  required int n,
  CompletionContract? contract,
  ReplanRequest? followUpTo,
}) {
  final subs = List.generate(
    n,
    (i) => PlannedSubrequest(
      index: i + 1,
      total: n,
      targetRelay: 'wss://r${i + 1}',
      filters: [
        Filter(kinds: const [1]),
      ],
    ),
  );
  return ExecutionPlan(
    planVersion: version,
    requestId: reqId,
    subrequests: subs,
    followUpTo: followUpTo,
    completionContract:
        contract ?? CompletionContract.queryDefault(expectedSubrequests: n),
  );
}

CoordinatorResult _eose(String req, String ver, int i, int n) =>
    CoordinatorResult(
      requestId: req,
      planVersion: ver,
      subrequestIndex: i,
      subrequestTotal: n,
      relayUrl: 'wss://r$i',
      kind: CoordinatorResultKind.eose,
    );

CoordinatorResult _err(String req, String ver, int i, int n, [String? msg]) =>
    CoordinatorResult(
      requestId: req,
      planVersion: ver,
      subrequestIndex: i,
      subrequestTotal: n,
      relayUrl: 'wss://r$i',
      kind: CoordinatorResultKind.error,
      message: msg ?? 'boom',
    );

void main() {
  test(
    'completes when all 1..N accounted and hook outcomes complete',
    () async {
      final h = _Harness(_query('r1'));
      addTearDown(h.close);

      h.collector.addPlan(_plan(reqId: 'r1', version: 'v1', n: 2));
      await h.flush();
      h.collector.onCoordinatorResult(_eose('r1', 'v1', 2, 2)); // out of order
      await h.flush();
      expect(h.terminals, isEmpty);
      h.collector.onCoordinatorResult(_eose('r1', 'v1', 1, 2));
      await h.flush();

      expect(h.terminals, hasLength(1));
      expect(h.terminals.single.kind, TerminalKind.completed);
      expect(h.directives.whereType<TeardownDirective>(), hasLength(1));
    },
  );

  test('5/5 accounted but onErr non-complete emits a replan request', () async {
    final h = _Harness(_query('r1'));
    addTearDown(h.close);

    h.collector.addPlan(_plan(reqId: 'r1', version: 'v1', n: 5));
    await h.flush();

    for (var i = 1; i <= 4; i++) {
      h.collector.onCoordinatorResult(_eose('r1', 'v1', i, 5));
      await h.flush();
    }
    expect(h.terminals, isEmpty);

    h.collector.onCoordinatorResult(_err('r1', 'v1', 5, 5, 'relay error'));
    await h.flush();

    expect(
      h.terminals,
      isEmpty,
      reason: 'request must stay open on non-complete hook outcome',
    );
    expect(h.replans, hasLength(1));
    expect(h.replans.single.fromPlanVersion, 'v1');

    // Routing feeds the follow-up plan back through the collector stream.
    h.collector.addPlan(_plan(reqId: 'r1', version: 'v2-followup', n: 1));
    await h.flush();
    h.collector.onCoordinatorResult(_eose('r1', 'v2-followup', 1, 1));
    await h.flush();

    expect(h.terminals, hasLength(1));
    expect(h.terminals.single.kind, TerminalKind.completed);
  });

  test(
    '5/5 accounted with no follow-up plan stays open until timeout',
    () async {
      final h = _Harness(_query('r1'));
      addTearDown(h.close);

      h.collector.addPlan(_plan(reqId: 'r1', version: 'v1', n: 2));
      await h.flush();
      h.collector.onCoordinatorResult(_eose('r1', 'v1', 1, 2));
      await h.flush();
      h.collector.onCoordinatorResult(_err('r1', 'v1', 2, 2));
      await h.flush();

      expect(
        h.terminals,
        isEmpty,
        reason: 'non-complete obligation stays pending',
      );
      expect(h.replans, hasLength(1));

      h.collector.timeout();
      await h.flush();
      expect(h.terminals, hasLength(1));
      expect(h.terminals.single.kind, TerminalKind.timedOut);
    },
  );

  test('informational NOTICE does not block completion', () async {
    final h = _Harness(_query('r1'));
    addTearDown(h.close);

    h.collector.addPlan(_plan(reqId: 'r1', version: 'v1', n: 1));
    await h.flush();
    h.collector.onCoordinatorResult(
      const CoordinatorResult(
        requestId: 'r1',
        planVersion: 'v1',
        subrequestIndex: 1,
        subrequestTotal: 1,
        relayUrl: 'wss://r1',
        kind: CoordinatorResultKind.notice,
        message: 'welcome',
      ),
    );
    await h.flush();
    h.collector.onCoordinatorResult(_eose('r1', 'v1', 1, 1));
    await h.flush();

    expect(h.replans, isEmpty);
    expect(h.terminals, hasLength(1));
    expect(h.terminals.single.kind, TerminalKind.completed);
  });

  test(
    'ReplanNotProduced resolves a fully accounted non-complete obligation',
    () async {
      final h = _Harness(_query('r1'));
      addTearDown(h.close);

      h.collector.addPlan(_plan(reqId: 'r1', version: 'v1', n: 1));
      await h.flush();
      h.collector.onCoordinatorResult(_err('r1', 'v1', 1, 1, 'CLOSED'));
      await h.flush();
      expect(h.terminals, isEmpty);
      expect(h.replans, hasLength(1));

      h.collector.onReplanNotProduced(h.replans.single);
      await h.flush();

      expect(h.terminals, hasLength(1));
      expect(h.terminals.single.kind, TerminalKind.completed);
    },
  );

  test(
    'collector is sole terminal authority (single terminal emission)',
    () async {
      final h = _Harness(_query('r1'));
      addTearDown(h.close);

      h.collector.addPlan(_plan(reqId: 'r1', version: 'v1', n: 1));
      await h.flush();
      h.collector.onCoordinatorResult(_eose('r1', 'v1', 1, 1));
      await h.flush();
      h.collector.cancel(reason: 'late'); // should be ignored after terminal
      await h.flush();

      expect(h.terminals, hasLength(1));
      expect(h.terminals.single.kind, TerminalKind.completed);
    },
  );

  test('subscription with explicitTerminalOnly does not complete on accounted plan', () async {
    final subReq = RequestDescriptor(
      requestId: 's1',
      name: null,
      kind: RequestKind.subscription,
      filters: [
        Filter(kinds: const [1]),
      ],
      explicitRelays: const ['wss://a'],
      hintedRelays: null,
      cacheRead: false,
      cacheWrite: false,
      closeOnEOSE: false,
      timeoutDuration: null,
      desiredCoverage: 1,
      auth: null,
    );
    final h = _Harness(subReq);
    addTearDown(h.close);

    h.collector.addPlan(
      _plan(
        reqId: 's1',
        version: 'v1',
        n: 1,
        contract: CompletionContract.subscriptionDefault(),
      ),
    );
    await h.flush();
    h.collector.onCoordinatorResult(_eose('s1', 'v1', 1, 1));
    await h.flush();

    expect(
      h.terminals,
      isEmpty,
      reason: 'EOSE/accounted must not complete subscription',
    );
    h.collector.cancel();
    await h.flush();
    expect(h.terminals, hasLength(1));
    expect(h.terminals.single.kind, TerminalKind.cancelled);
  });

  test('event delivery forwarded with provenance', () async {
    final h = _Harness(_query('r1'));
    addTearDown(h.close);

    h.collector.addPlan(_plan(reqId: 'r1', version: 'v1', n: 1));
    await h.flush();
    final event = Nip01Event(
      pubKey: 'a' * 64,
      kind: 1,
      tags: const [],
      content: 'hi',
    );
    h.collector.onCoordinatorResult(
      CoordinatorResult(
        requestId: 'r1',
        planVersion: 'v1',
        subrequestIndex: 1,
        subrequestTotal: 1,
        relayUrl: 'wss://r1',
        kind: CoordinatorResultKind.event,
        event: event,
      ),
    );
    await h.flush();

    expect(h.delivered, hasLength(1));
    expect(h.delivered.single.event.id, event.id);
    expect(h.delivered.single.provenance.source, 'wss://r1');
    expect(h.delivered.single.provenance.planVersion, 'v1');
    expect(h.delivered.single.provenance.subrequestIndex, 1);
  });

  test('every failed subrequest is followed up on its own', () async {
    final h = _Harness(_query('q'));
    addTearDown(h.close);
    h.collector.addPlan(_plan(reqId: 'q', version: 'v1', n: 3));
    h.collector.onCoordinatorResult(_err('q', 'v1', 1, 3));
    h.collector.onCoordinatorResult(_err('q', 'v1', 2, 3));
    h.collector.onCoordinatorResult(_err('q', 'v1', 2, 3));
    h.collector.onCoordinatorResult(_eose('q', 'v1', 3, 3));
    await h.flush();

    expect(h.replans.map((r) => (r.subrequestIndex, r.relayUrl)), [
      (1, 'wss://r1'),
      (2, 'wss://r2'),
    ]);

    h.collector.addPlan(
      _plan(reqId: 'q', version: 'v2', n: 1, followUpTo: h.replans.first),
    );
    h.collector.onCoordinatorResult(_eose('q', 'v2', 1, 1));
    await h.flush();
    expect(h.terminals, isEmpty);

    h.collector.addPlan(
      _plan(reqId: 'q', version: 'v3', n: 1, followUpTo: h.replans.last),
    );
    h.collector.onCoordinatorResult(_eose('q', 'v3', 1, 1));
    await h.flush();
    expect(h.terminals.map((t) => t.kind), [TerminalKind.completed]);
  });

  test('failures beyond the depth limit do not fail the request', () async {
    final h = _Harness(_query('q'));
    addTearDown(h.close);
    h.collector.addPlan(_plan(reqId: 'q', version: 'v0', n: 1));
    for (var depth = 0; depth <= h.collector.maxReplanDepth; depth++) {
      h.collector.onCoordinatorResult(_err('q', 'v$depth', 1, 1));
      await h.flush();
      if (depth == h.collector.maxReplanDepth) break;
      h.collector.addPlan(
        _plan(
          reqId: 'q',
          version: 'v${depth + 1}',
          n: 1,
          followUpTo: h.replans.last,
        ),
      );
    }
    expect(h.replans, hasLength(h.collector.maxReplanDepth));
    expect(h.terminals.map((t) => t.kind), [TerminalKind.completed]);
  });
}
