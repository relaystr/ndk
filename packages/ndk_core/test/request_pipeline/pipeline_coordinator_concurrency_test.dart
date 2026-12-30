import 'dart:async';
import 'dart:convert';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

const _a = 'wss://slow.test';
const _b = 'wss://fast.test';

class _GateTransport implements NostrTransport {
  final bool autoOpen;
  final void Function(_GateTransport transport, List<dynamic> message)? onReq;
  final List<List<dynamic>> received = [];
  final _incoming = StreamController<dynamic>.broadcast();
  final Completer<void> _opened = Completer<void>();
  bool dropped = false;

  _GateTransport({this.autoOpen = false, this.onReq}) {
    if (autoOpen) _opened.complete();
  }

  @override
  late Future<void> ready = _opened.future;

  @override
  bool isOpen() => _opened.isCompleted && !dropped;

  @override
  bool isConnecting() => false;

  @override
  Future<void> close() async {
    if (!_opened.isCompleted) _opened.complete();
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
    onReq?.call(this, msg);
  }

  @override
  int? closeCode() => null;

  @override
  String? closeReason() => null;

  void emit(String frame) => _incoming.add(frame);

  void open() {
    if (!_opened.isCompleted) _opened.complete();
  }
}

class _Factory implements NostrTransportFactory {
  final Map<String, List<NostrTransport>> _byUrl;

  _Factory(this._byUrl);

  @override
  NostrTransport call(
    String url, {
    Function? onReconnect,
    Function(int?, Object?, String?)? onDisconnect,
  }) => _byUrl[url]!.removeAt(0);
}

Future<void> _waitUntil(
  bool Function() predicate, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('condition was not met before the timeout');
    }
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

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

  late PipelineRelayPool pool;
  late PipelineAuth auth;
  late PipelineCoordinator coordinator;
  late List<CoordinatorResult> results;

  void start(
    Map<String, List<NostrTransport>> byUrl, {
    Duration connectTimeout = const Duration(seconds: 5),
  }) {
    results = [];
    pool = PipelineRelayPool(
      transportFactory: _Factory(byUrl),
      connectTimeout: connectTimeout,
    );
    auth = PipelineAuth(
      openConnection: (key, {source = ConnectionSource.explicit}) =>
          pool.connect(key, connectionSource: source),
      sendAuthEvent: pool.sendAuth,
      generationOf: pool.generationOf,
    );
    pool.attachAuth(auth);
    coordinator = PipelineCoordinator(
      pool: pool,
      auth: auth,
      sinks: PipelineSinks(pushResult: results.add),
    );
  }

  tearDown(() async {
    coordinator.dispose();
    await auth.dispose();
    await pool.closeAll();
  });

  RequestDescriptor descriptor({AuthPolicy? authPolicy, required String id}) =>
      RequestDescriptor(
        requestId: id,
        name: null,
        kind: RequestKind.query,
        filters: [
          Filter(kinds: const [1]),
        ],
        explicitRelays: [_a, _b],
        hintedRelays: null,
        cacheRead: false,
        cacheWrite: false,
        closeOnEOSE: true,
        timeoutDuration: null,
        desiredCoverage: 1,
        auth: authPolicy,
      );

  Future<void> flush() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  test('a request closed while its relay connects is never sent', () async {
    final slow = _GateTransport();
    final fast = _GateTransport(autoOpen: true);
    start({
      _a: [slow],
      _b: [fast],
    });

    final handle = RequestPipeline(
      routingPolicy: SimpleRoutingPolicy(defaultRelays: const []),
      coordinatorFactory: (sinks, request) => coordinator = PipelineCoordinator(
        pool: pool,
        auth: auth,
        sinks: sinks,
      ),
    ).start(descriptor(id: 'req-closed-early'));

    await _waitUntil(() => fast.received.isNotEmpty);
    await handle.cancel();
    await flush();
    expect(fast.received.map((m) => m[0]), [
      'REQ',
      'CLOSE',
    ], reason: 'a slow relay must not hold back the CLOSE of the others');

    slow.open();
    await pool.connect(RelayConnectionKey.anonymous(_a));
    await flush();
    expect(slow.received, isEmpty);
  });

  test('dispatches subrequests concurrently instead of serially', () async {
    final slow = _GateTransport();
    final fast = _GateTransport(autoOpen: true);
    start({
      _a: [slow],
      _b: [fast],
    });
    coordinator.registerRequest(descriptor(id: 'req-concurrent'));

    final plan = ExecutionPlan(
      planVersion: 'req-concurrent:initial',
      requestId: 'req-concurrent',
      subrequests: [
        PlannedSubrequest(
          index: 1,
          total: 2,
          targetRelay: _a,
          filters: [
            Filter(kinds: const [1]),
          ],
        ),
        PlannedSubrequest(
          index: 2,
          total: 2,
          targetRelay: _b,
          filters: [
            Filter(kinds: const [1]),
          ],
        ),
      ],
      completionContract: CompletionContract.queryDefault(
        expectedSubrequests: 2,
      ),
    );

    final execution = coordinator.execute(plan);
    await _waitUntil(() => fast.received.any((m) => m[0] == 'REQ'));
    expect(
      slow.received.where((m) => m[0] == 'REQ'),
      isEmpty,
      reason: 'the slow relay must not block the fast one',
    );

    slow.open();
    await execution;
    expect(slow.received.where((m) => m[0] == 'REQ'), hasLength(1));
  });

  test(
    'teardown during auth retry sends no REQ and leaves no registration',
    () async {
      final refusing = _GateTransport(
        autoOpen: true,
        onReq: (transport, msg) {
          if (msg[0] == 'REQ') {
            transport.emit(
              jsonEncode(['CLOSED', msg[1], 'auth-required: please']),
            );
          }
        },
      );
      final retryConnection = _GateTransport();
      start({
        _a: [refusing, retryConnection],
      });
      coordinator.registerRequest(
        descriptor(id: 'req-cancel', authPolicy: AuthPolicy.allow(account)),
      );

      final plan = ExecutionPlan(
        planVersion: 'req-cancel:initial',
        requestId: 'req-cancel',
        subrequests: [
          PlannedSubrequest(
            index: 1,
            total: 1,
            targetRelay: _a,
            filters: [
              Filter(kinds: const [1]),
            ],
          ),
        ],
        completionContract: CompletionContract.queryDefault(),
      );

      await coordinator.execute(plan);
      // Let the CLOSED frame schedule the auth retry, which now waits on the
      // second connection opening.
      await flush();
      expect(retryConnection.isOpen(), isFalse);

      await coordinator.teardown('req-cancel');
      retryConnection.open();
      await flush();

      expect(
        retryConnection.received.where((m) => m[0] == 'REQ'),
        isEmpty,
        reason: 'no REQ may be sent for a cancelled request',
      );
      expect(pool.forRequest('req-cancel'), isEmpty);
    },
  );

  group('auth-required', () {
    ExecutionPlan planFor(String id) => ExecutionPlan(
      planVersion: '$id:initial',
      requestId: id,
      subrequests: [
        PlannedSubrequest(
          index: 1,
          total: 1,
          targetRelay: _a,
          filters: [
            Filter(kinds: const [1]),
          ],
        ),
      ],
      completionContract: CompletionContract.queryDefault(),
    );

    _GateTransport refusing({bool login = false, int refusals = 1}) =>
        _GateTransport(
          autoOpen: true,
          onReq: (transport, msg) {
            if (msg[0] == 'REQ') {
              for (var i = 0; i < refusals; i++) {
                transport.emit(
                  jsonEncode(['CLOSED', msg[1], 'auth-required: please']),
                );
              }
              if (login) transport.emit(jsonEncode(['AUTH', 'challenge']));
            }
            if (msg[0] == 'AUTH') {
              transport.emit(jsonEncode(['OK', msg[1]['id'], true, '']));
            }
          },
        );

    int reqs(_GateTransport transport) =>
        transport.received.where((m) => m[0] == 'REQ').length;

    test('from an authenticated connection ends the request', () async {
      final bound = refusing(login: true);
      start({
        _a: [refusing(), bound],
      });
      coordinator.registerRequest(
        descriptor(id: 'refused', authPolicy: AuthPolicy.allow(account)),
      );

      await coordinator.execute(planFor('refused'));
      await _waitUntil(
        () => results.any((r) => r.kind == CoordinatorResultKind.closed),
      );
      await flush();

      expect(reqs(bound), 2, reason: 'once before and once after the AUTH');
      expect(
        results.where((r) => r.kind == CoordinatorResultKind.closed),
        hasLength(1),
      );
    });

    test('is retried once a connection lost after the login is back', () async {
      late final _GateTransport bound;
      bound = _GateTransport(
        autoOpen: true,
        onReq: (transport, msg) {
          if (msg[0] == 'REQ') {
            transport.emit(
              jsonEncode(['CLOSED', msg[1], 'auth-required: please']),
            );
            transport.emit(jsonEncode(['AUTH', 'challenge']));
          }
          if (msg[0] == 'AUTH') {
            transport.emit(jsonEncode(['OK', msg[1]['id'], true, '']));
            transport.dropped = true;
          }
        },
      );
      final replacement = _GateTransport();
      start({
        _a: [refusing(), bound, replacement],
      }, connectTimeout: const Duration(milliseconds: 100));
      coordinator.registerRequest(
        descriptor(id: 'lost', authPolicy: AuthPolicy.allow(account)),
      );

      await coordinator.execute(planFor('lost'));
      await _waitUntil(() => bound.dropped);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(
        results.map((r) => r.kind),
        isNot(contains(CoordinatorResultKind.notSent)),
      );

      replacement.open();
      await _waitUntil(() => reqs(replacement) == 1);
    });

    test('repeated for one REQ is answered once', () async {
      final bound = refusing(login: true, refusals: 20);
      start({
        _a: [refusing(refusals: 20), bound],
      });
      coordinator.registerRequest(
        descriptor(id: 'spam', authPolicy: AuthPolicy.allow(account)),
      );

      await coordinator.execute(planFor('spam'));
      await _waitUntil(
        () => results.any((r) => r.kind == CoordinatorResultKind.closed),
      );
      await flush();

      expect(reqs(bound), 2);
      expect(bound.received.where((m) => m[0] == 'AUTH'), hasLength(1));
    });
  });
}
