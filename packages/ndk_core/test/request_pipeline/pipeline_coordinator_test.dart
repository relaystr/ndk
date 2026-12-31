import 'dart:async';
import 'dart:convert';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

class _Relay implements NostrTransport {
  final List<Nip01Event> stored;
  final bool refuseAuth;
  final List<List<dynamic>> received = [];
  final _incoming = StreamController<dynamic>.broadcast();
  bool _open = true;

  _Relay({this.stored = const [], this.refuseAuth = false});

  @override
  Future<void> ready = Future.value();

  @override
  bool isOpen() => _open;

  @override
  bool isConnecting() => false;

  @override
  Future<void> close() async {
    _open = false;
    await _incoming.close();
  }

  @override
  StreamSubscription listen(
    void Function(dynamic) onData, {
    Function? onError,
    void Function()? onDone,
  }) => _incoming.stream.listen(onData, onError: onError, onDone: onDone);

  @override
  void send(dynamic data) {
    final msg = jsonDecode(data as String) as List<dynamic>;
    received.add(msg);
    if (msg[0] == 'REQ') {
      if (refuseAuth) {
        _incoming.add(jsonEncode(['CLOSED', msg[1], 'auth-required: please']));
        return;
      }
      _incoming.add(jsonEncode(['AUTH', 'challenge']));
      for (final event in stored) {
        _incoming.add(
          jsonEncode([
            'EVENT',
            msg[1],
            Nip01EventModel.fromEntity(event).toJson(),
          ]),
        );
      }
      _incoming.add(jsonEncode(['EOSE', msg[1]]));
    } else if (msg[0] == 'AUTH') {
      final authEvent = msg[1] as Map<String, dynamic>;
      _incoming.add(jsonEncode(['OK', authEvent['id'], true, '']));
    }
  }

  @override
  int? closeCode() => null;

  @override
  String? closeReason() => null;
}

class _Relays implements NostrTransportFactory {
  final Map<String, List<Nip01Event>> stored;
  final List<_Relay> opened = [];
  bool firstRefusesAuth;

  _Relays({this.stored = const {}, this.firstRefusesAuth = false});

  @override
  NostrTransport call(
    String url, {
    Function? onReconnect,
    Function(int?, Object?, String?)? onDisconnect,
  }) {
    final relay = _Relay(
      stored: stored[url] ?? const [],
      refuseAuth: firstRefusesAuth && opened.isEmpty,
    );
    opened.add(relay);
    return relay;
  }
}

const _a = 'wss://coordinator.test';

void main() {
  final keyPair = Bip340.generatePrivateKey();
  final account = Account(
    type: AccountType.privateKey,
    pubkey: keyPair.publicKey,
    signer: Bip340EventSigner(
      privateKey: keyPair.privateKey,
      publicKey: keyPair.publicKey,
    ),
  );

  Nip01Event note(String content) => Nip01Event(
    pubKey: keyPair.publicKey,
    kind: 1,
    tags: const [],
    content: content,
  );

  late _Relays relays;
  late PipelineRelayPool pool;
  late PipelineAuth auth;
  late PipelineCoordinator coordinator;
  late List<CoordinatorResult> results;
  late List<RelayRequestStatus> statuses;
  late List<String> reportedRelays;
  late List<(String, RelayRequestStatus)> outcomes;

  void start({bool refusesAuth = false}) {
    relays = _Relays(
      stored: {
        _a: [note('from relay')],
      },
      firstRefusesAuth: refusesAuth,
    );
    pool = PipelineRelayPool(transportFactory: relays);
    auth = PipelineAuth(
      openConnection: (key, {source = ConnectionSource.explicit}) =>
          pool.connect(key, connectionSource: source),
      sendAuthEvent: pool.sendAuth,
      generationOf: pool.generationOf,
    );
    pool.attachAuth(auth);
    results = [];
    statuses = [];
    reportedRelays = [];
    outcomes = [];
    coordinator = PipelineCoordinator(
      pool: pool,
      auth: auth,
      sinks: PipelineSinks(pushResult: results.add),
      onRelayOutcome: (requestId, key, filters, status, {message}) {
        statuses.add(status);
        reportedRelays.add(key.url);
        outcomes.add((key.url, status));
      },
    );
  }

  tearDown(() async {
    coordinator.dispose();
    await auth.dispose();
    await pool.closeAll();
  });

  RequestDescriptor descriptor({AuthPolicy? authPolicy}) => RequestDescriptor(
    requestId: 'req-1',
    name: null,
    kind: RequestKind.query,
    filters: [
      Filter(kinds: const [1]),
    ],
    explicitRelays: [_a],
    hintedRelays: null,
    cacheRead: false,
    cacheWrite: false,
    closeOnEOSE: true,
    timeoutDuration: null,
    desiredCoverage: 1,
    auth: authPolicy,
  );

  ExecutionPlan plan({String version = 'initial', String relay = _a}) =>
      ExecutionPlan(
        planVersion: 'req-1:$version',
        requestId: 'req-1',
        subrequests: [
          PlannedSubrequest(
            index: 1,
            total: 1,
            targetRelay: relay,
            filters: [
              Filter(kinds: const [1]),
            ],
          ),
        ],
        completionContract: CompletionContract.queryDefault(),
      );

  Future<void> flush() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  test('executes a plan and emits indexed results', () async {
    start();
    coordinator.registerRequest(descriptor());
    await coordinator.execute(plan());
    await flush();

    expect(
      results.map((r) => r.kind),
      containsAll([
        CoordinatorResultKind.dispatched,
        CoordinatorResultKind.event,
        CoordinatorResultKind.eose,
      ]),
    );
    expect(
      results
          .where((r) => r.kind == CoordinatorResultKind.event)
          .single
          .event
          ?.content,
      'from relay',
    );
    expect(
      results.every((r) => r.subrequestIndex == 1 && r.subrequestTotal == 1),
      isTrue,
    );
    expect(statuses, contains(RelayRequestStatus.eose));
  });

  test(
    'retries auth-required CLOSED using the standalone auth component',
    () async {
      start(refusesAuth: true);
      coordinator.registerRequest(
        descriptor(authPolicy: AuthPolicy.allow(account)),
      );
      await coordinator.execute(plan());
      await flush();

      expect(relays.opened, hasLength(2));
      expect(results.map((r) => r.kind), contains(CoordinatorResultKind.auth));
      expect(
        results
            .where((r) => r.kind == CoordinatorResultKind.event)
            .single
            .event
            ?.content,
        'from relay',
      );
      expect(
        auth.isAuthenticated(
          RelayConnectionKey.authenticated(_a, account.pubkey),
        ),
        isTrue,
      );
    },
  );

  test('outcomes of a follow-up plan name its own relay', () async {
    const replacement = 'wss://replacement.test';
    start();
    coordinator.registerRequest(descriptor());
    await coordinator.execute(plan());
    await coordinator.execute(plan(version: 'followup', relay: replacement));
    final expected = {
      (_a, RelayRequestStatus.eose),
      (replacement, RelayRequestStatus.eose),
    };
    final deadline = DateTime.now().add(const Duration(seconds: 3));
    while (!outcomes.toSet().containsAll(expected) &&
        DateTime.now().isBefore(deadline)) {
      await flush();
    }

    expect(outcomes.toSet(), containsAll(expected));
  });
}
