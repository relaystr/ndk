import 'dart:async';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

import 'support/fake_relays.dart';

const _a = 'wss://a.test';
const _b = 'wss://b.test';
const _c = 'wss://c.test';

class _Accounts implements AuthAccounts {
  @override
  final Map<String, Account> accounts;
  final Account? logged;

  _Accounts(List<Account> all, {this.logged})
    : accounts = {for (final account in all) account.pubkey: account};

  @override
  Account? getLoggedAccount() => logged;
}

class _Policy implements BroadcastRoutingPolicy {
  final Stream<BroadcastPlanningOutput> Function(
    Stream<BroadcastPlanningInput> inputs,
  )
  _route;

  _Policy(this._route);

  @override
  Stream<BroadcastPlanningOutput> route(
    Stream<BroadcastPlanningInput> inputs,
  ) => _route(inputs);
}

BroadcastPlanProduced _planOf(
  BroadcastPlanningInput input,
  List<String> urls,
) => BroadcastPlanProduced(
  BroadcastPlan(
    broadcastId: input.broadcast.broadcastId,
    planVersion: urls.join(','),
    origin: BroadcastPlanOrigin.gossip,
    targets: [
      for (final url in urls)
        BroadcastTarget(
          relayUrl: url,
          reasons: const [BroadcastTargetReason(BroadcastTargetRole.inbox)],
        ),
    ],
  ),
);

Account _account() {
  final keyPair = Bip340.generatePrivateKey();
  return Account(
    type: AccountType.privateKey,
    pubkey: keyPair.publicKey,
    signer: Bip340EventSigner(
      privateKey: keyPair.privateKey,
      publicKey: keyPair.publicKey,
    ),
  );
}

void main() {
  late FakeRelays relays;
  late PipelineRelayPool pool;
  late PipelineAuth auth;
  late BroadcastPipeline pipeline;
  late Account author;

  void start({
    BroadcastRoutingPolicy? policy,
    AuthAccounts? accounts,
    AuthHandler? authHandler,
    int maxConcurrentTargets = 50,
    BroadcastSkipCheck? skipCheck,
  }) {
    pool = PipelineRelayPool(transportFactory: relays);
    auth = PipelineAuth(
      accounts: accounts,
      authHandler: authHandler,
      openConnection: (key, {source = ConnectionSource.explicit}) =>
          pool.connect(key, connectionSource: source),
      sendAuthEvent: pool.sendAuth,
      generationOf: pool.generationOf,
    );
    pool.attachAuth(auth);
    pipeline = BroadcastPipeline(
      pool: pool,
      auth: auth,
      routingPolicy:
          policy ?? DirectBroadcastRoutingPolicy(defaultRelays: [_a, _b]),
      maxConcurrentTargets: maxConcurrentTargets,
      skipCheck: skipCheck,
    );
    addTearDown(() async {
      pipeline.dispose();
      await auth.dispose();
      await pool.closeAll();
    });
  }

  Nip01Event note([String content = 'hello']) => Nip01Event(
    pubKey: author.pubkey,
    kind: 1,
    tags: const [],
    content: content,
  );

  Future<List<RelayBroadcastResponse>> send({
    List<String>? to,
    AuthPolicy? authPolicy,
    double considerDonePercent = 1,
    Duration timeout = const Duration(seconds: 5),
  }) => pipeline
      .broadcast(
        event: note(),
        signer: author.signer,
        timeout: timeout,
        explicitRelays: to,
        considerDonePercent: considerDonePercent,
        auth: authPolicy,
      )
      .broadcastDoneFuture;

  Future<void> until(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) fail('condition never held');
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  setUp(() {
    relays = FakeRelays();
    author = _account();
  });

  test('planning alone sends nothing', () async {
    start();
    final plan = await pipeline.plan(
      event: note(),
      timeout: const Duration(seconds: 1),
    );
    expect(plan?.targets.keys, [_a, _b]);
    expect(relays.sockets, isEmpty);
    pipeline.dispose();
    expect(
      await pipeline.plan(event: note(), timeout: const Duration(seconds: 1)),
      isNull,
    );
  });

  test('planning alone has no answer when the policy has none', () async {
    for (final policy in [
      _Policy((_) => const Stream.empty()),
      _Policy((inputs) => inputs.map((_) => throw StateError('broken'))),
      _Policy((_) => StreamController<BroadcastPlanningOutput>().stream),
    ]) {
      start(policy: policy);
      expect(
        await pipeline.plan(
          event: note(),
          timeout: const Duration(milliseconds: 50),
        ),
        isNull,
      );
    }
  });

  group('direct publishing', () {
    test('signs once and sends to every configured relay', () async {
      start();
      final event = note();
      final response = pipeline.broadcast(
        event: event,
        signer: author.signer,
        timeout: const Duration(seconds: 5),
      );

      expect(response.publishEvent, same(event));
      final result = await response.broadcastDoneFuture;
      expect(result.map((r) => (r.relayUrl, r.broadcastSuccessful)), [
        (_a, true),
        (_b, true),
      ]);
      expect(relays.eventsAt(_a), 1);
      expect(relays.eventsAt(_b), 1);
    });

    test('explicit relays replace the configured ones', () async {
      start();
      final result = await send(to: [_c, 'wss://C.test/']);
      expect(result.single.relayUrl, _c);
      expect(relays.sockets.map((socket) => socket.url), [_c]);
    });

    test('an empty list of explicit relays publishes nowhere', () async {
      start();
      expect(await send(to: []), isEmpty);
      expect(relays.sockets, isEmpty);
    });

    test('failures at relays are results', () async {
      start();
      relays
        ..refused.add(_a)
        ..answers[_b] = reject('blocked: no');
      final stopwatch = Stopwatch()..start();
      final result = await send();

      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
      expect(result.map((r) => (r.okReceived, r.broadcastSuccessful)), [
        (false, false),
        (true, false),
      ]);
      expect(
        result.first.msg,
        'error: could not connect to $_a: Bad state: connection refused',
      );
      expect(result.last.msg, 'blocked: no');
    });

    test('waits for a relay that is slow to connect', () async {
      start();
      relays.opensAfter[_a] = const Duration(milliseconds: 3300);
      final result = await send(to: [_a]);
      expect(result.single.broadcastSuccessful, isTrue);
    });

    test('a skip reason keeps the event from being sent', () async {
      start(skipCheck: (event) async => 'obsolete');
      final result = await send(to: [_a]);
      expect(result.single.msg, 'obsolete');
      expect(relays.eventsAt(_a), 0);
    });

    test('works on a limited number of relays at a time', () async {
      start(maxConcurrentTargets: 1);
      relays.answers[_a] = silent;
      final pending = send();
      await until(() => relays.eventsAt(_a) == 1);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(relays.socketsOf(_b), isEmpty);

      final socket = relays.socketsOf(_a).single;
      socket.emit(['OK', socket.events.single, true, '']);
      expect((await pending).every((r) => r.broadcastSuccessful), isTrue);
    });
  });

  group('completion', () {
    test('a fast relay does not hide a silent one', () async {
      start();
      relays.answers[_b] = silent;
      final response = pipeline.broadcast(
        event: note(),
        signer: author.signer,
        timeout: const Duration(milliseconds: 300),
      );
      final updates = response.broadcastDone.toList();
      final result = await response.broadcastDoneFuture;

      expect(result.map((r) => (r.relayUrl, r.okReceived, r.msg)), [
        (_a, true, ''),
        (_b, false, 'timed out waiting for the relay'),
      ]);
      expect((await updates).first, hasLength(2));
    });

    test('early completion still sends to the other relays', () async {
      start();
      relays.opensAfter[_b] = const Duration(milliseconds: 300);
      final result = await send(considerDonePercent: 0.5);

      expect(result.map((r) => r.broadcastSuccessful), [true, false]);
      expect(relays.eventsAt(_b), 0);
      await until(() => relays.eventsAt(_b) == 1);
    });

    test('nothing is sent once the timeout has passed', () async {
      start();
      relays.opensAfter[_a] = const Duration(milliseconds: 300);
      final result = await send(
        to: [_a],
        timeout: const Duration(milliseconds: 100),
      );
      expect(result.single.okReceived, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(relays.eventsAt(_a), 0);
    });

    test('disposing ends broadcasts and sends nothing again', () async {
      start();
      relays.answers[_a] = silent;
      final pending = send(to: [_a]);
      await until(() => relays.eventsAt(_a) == 1);

      pipeline.dispose();
      await pool.closeAll();
      expect((await pending).single.okReceived, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(relays.sockets, hasLength(1));
      expect(await send(to: [_a]), isEmpty);
      expect(relays.sockets, hasLength(1));
    });
  });

  group('errors', () {
    test('an unsigned event without a signer fails the future', () async {
      start();
      final response = pipeline.broadcast(
        event: note(),
        timeout: const Duration(seconds: 1),
      );
      await expectLater(response.broadcastDone, emitsDone);
      await expectLater(
        response.broadcastDoneFuture,
        throwsA(isA<StateError>()),
      );
      expect(relays.sockets, isEmpty);
    });

    test('a failed broadcast nobody waits for is not uncaught', () async {
      final uncaught = <Object>[];
      await runZonedGuarded(() async {
        start();
        pipeline.broadcast(event: note(), timeout: const Duration(seconds: 1));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }, (error, stackTrace) => uncaught.add(error));
      expect(uncaught, isEmpty);
    });

    for (final (name, policy) in <(String, BroadcastRoutingPolicy)>[
      ('throws', _Policy((inputs) => throw StateError('planning'))),
      ('emits an error', _Policy((inputs) => Stream.error(StateError('no')))),
      ('emits nothing', _Policy((inputs) => const Stream.empty())),
    ]) {
      test('a policy that $name fails the future', () async {
        start(policy: policy);
        await expectLater(send(), throwsA(isA<StateError>()));
      });
    }

    test('a policy that never answers runs into the timeout', () async {
      start(policy: _Policy((inputs) => StreamController<Never>().stream));
      expect(await send(timeout: const Duration(milliseconds: 100)), isEmpty);
    });
  });

  group('follow-ups', () {
    test('a failed target is replaced by the next relay', () async {
      final inputs = <FollowUpBroadcastPlanningInput>[];
      start(
        policy: _Policy(
          (stream) => stream.map((input) {
            if (input is! FollowUpBroadcastPlanningInput) {
              return _planOf(input, [_a, _b]);
            }
            inputs.add(input);
            return input.attemptedRelays.contains(_c)
                ? BroadcastPlanNotProduced(input)
                : _planOf(input, [_c]);
          }),
        ),
      );
      relays
        ..answers[_a] = reject('blocked: a')
        ..answers[_c] = reject('blocked: c');
      final result = await send();

      expect(result.map((r) => (r.relayUrl, r.broadcastSuccessful)), [
        (_a, false),
        (_b, true),
        (_c, false),
      ]);
      expect(inputs.map((input) => input.failedTarget.relayUrl), [_a, _c]);
      expect(inputs.first.fromPlanVersion, '$_a,$_b');
      expect(inputs.first.outcome.message, 'blocked: a');
      expect(inputs.first.attemptedRelays, {_a, _b});
    });

    test('a policy cannot add to the explicit relays', () async {
      start(policy: _Policy((s) => s.map((input) => _planOf(input, [_a, _b]))));
      final result = await send(to: [_a]);
      expect(result.single.relayUrl, _a);
      expect(relays.socketsOf(_b), isEmpty);
    });
  });

  group('connections', () {
    test('sends once more when the connection drops', () async {
      start();
      relays.answers[_a] = (socket, id) {
        if (relays.eventsAt(_a) > 1) return accept(socket, id);
        scheduleMicrotask(socket.drop);
        return null;
      };
      final result = await send(to: [_a]);
      expect(result.single.broadcastSuccessful, isTrue);
      expect(relays.eventsAt(_a), 2);
      expect(
        relays.socketsOf(_a).where((socket) => !socket.closed),
        hasLength(1),
        reason: 'the dead transport must not keep reconnecting on its own',
      );
    });
  });

  group('AUTH', () {
    EventAnswer authRequired({bool challenge = true}) => (socket, id) {
      if (socket.authenticated) return accept(socket, id);
      if (challenge) socket.emit(['AUTH', 'challenge']);
      return ['OK', id, false, 'auth-required: who are you'];
    };

    test('never reveals nobody', () async {
      start();
      relays.answers[_a] = authRequired();
      final result = await send(to: [_a], authPolicy: const AuthPolicy.never());
      expect(result.single.broadcastSuccessful, isFalse);
      expect(result.single.msg, startsWith('auth-required'));
      expect(relays.socketsOf(_a), hasLength(1));
      expect(relays.socketsOf(_a).single.auths, isEmpty);
    });

    test('allow moves to a bound connection once refused', () async {
      start();
      relays.answers[_a] = authRequired();
      final result = await send(to: [_a], authPolicy: AuthPolicy.allow(author));
      expect(result.single.broadcastSuccessful, isTrue);
      final [anonymous, bound] = relays.socketsOf(_a);
      expect(anonymous.auths, isEmpty);
      expect(anonymous.events, hasLength(1));
      expect(bound.auths, hasLength(1));
    });

    test('require never opens the anonymous connection', () async {
      start();
      relays.answers[_a] = authRequired();
      final result = await send(
        to: [_a],
        authPolicy: AuthPolicy.require(author),
      );
      expect(result.single.broadcastSuccessful, isTrue);
      expect(relays.socketsOf(_a).single.auths, hasLength(1));
    });

    test('a relay that still refuses after AUTH ends the attempt', () async {
      start();
      relays.answers[_a] = (socket, id) {
        socket.emit(['AUTH', 'challenge']);
        return ['OK', id, false, 'auth-required: members only'];
      };
      final result = await send(to: [_a], authPolicy: AuthPolicy.allow(author));
      expect(result.single.okReceived, isFalse);
      expect(result.single.msg, 'auth-required: members only');
      expect(relays.eventsAt(_a), 3);
    });

    test('a relay that never challenges ends the attempt', () async {
      start();
      relays.answers[_a] = authRequired(challenge: false);
      final result = await send(
        to: [_a],
        authPolicy: AuthPolicy.require(author),
      );
      expect(result.single.msg, 'auth-required: authentication failed');
    });

    test('a declined identity is not revealed', () async {
      start(authHandler: (url, pubkey) async => false);
      relays.answers[_a] = authRequired();
      final allowed = await send(
        to: [_a],
        authPolicy: AuthPolicy.allow(author),
      );
      final reason =
          'error: auth connection failed: '
          'not allowed to authenticate as ${author.pubkey}';
      expect(allowed.single.msg, reason);
      expect(relays.socketsOf(_a), hasLength(1));

      final required = await send(
        to: [_b],
        authPolicy: AuthPolicy.require(author),
      );
      expect(required.single.broadcastSuccessful, isFalse);
      expect(required.single.msg, reason);
      expect(relays.socketsOf(_b), isEmpty);
    });

    test('without a policy the author is asked for before the login', () async {
      final asked = <String>[];
      final logged = _account();
      start(
        accounts: _Accounts([author, logged], logged: logged),
        authHandler: (url, pubkey) async {
          asked.add(pubkey);
          return true;
        },
      );
      relays.answers[_a] = authRequired();
      final result = await send(to: [_a]);
      expect(result.single.broadcastSuccessful, isTrue);
      expect(asked, [author.pubkey]);
    });

    test('without a policy or a handler nobody is revealed', () async {
      start(accounts: _Accounts([author], logged: author));
      relays.answers[_a] = authRequired();
      final result = await send(to: [_a]);
      expect(result.single.broadcastSuccessful, isFalse);
      expect(relays.socketsOf(_a), hasLength(1));
    });

    test('the timeout stands still while the handler decides', () async {
      start(
        authHandler: (url, pubkey) async {
          await Future<void>.delayed(const Duration(milliseconds: 900));
          return true;
        },
      );
      relays.answers[_a] = authRequired();
      final result = await send(
        to: [_a],
        authPolicy: AuthPolicy.require(author),
        timeout: const Duration(milliseconds: 700),
      );
      expect(result.single.broadcastSuccessful, isTrue);
    });
  });
}
