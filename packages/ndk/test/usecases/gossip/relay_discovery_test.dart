import 'dart:async';

import 'package:ndk/domain_layer/usecases/gossip/gossip_relay_directory.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_associations.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_discovery.dart';
import 'package:ndk/entities.dart';
import 'package:test/test.dart';

import 'gossip_fixtures.dart';

const _indexer = 'wss://indexer.test';

void main() {
  late _FakeQuery query;
  late MemoryRelayLists store;
  late DateTime now;

  setUp(() {
    query = _FakeQuery();
    store = MemoryRelayLists([]);
    now = DateTime(2026);
  });

  RelayDiscovery discovery({
    MemoryRelayLists? into,
    Iterable<String> relays = const [_indexer],
    Set<String> blocked = const {},
    int batchSize = 2,
    int maxConcurrentQueries = 2,
    int maxRemembered = 100,
    Duration timeout = const Duration(seconds: 5),
  }) => RelayDiscovery(
    query: query,
    store: into ?? store,
    discoveryRelays: relays,
    isAllowed: (url) => !blocked.contains(url),
    now: () => now,
    batchSize: batchSize,
    maxConcurrentQueries: maxConcurrentQueries,
    maxRemembered: maxRemembered,
    timeout: timeout,
  );

  GossipRelayDirectory directory({
    RelayDiscovery? using,
    MemoryRelayLists? over,
    bool useContactLists = false,
  }) => GossipRelayDirectory(
    store: over ?? store,
    discovery: using ?? discovery(),
    useContactLists: useContactLists,
  );

  Nip01Event listOf(
    String pubkey,
    String relay, {
    int createdAt = 1700000000,
  }) => relayList(pubkey, [
    ['r', relay],
  ], createdAt: createdAt);

  Future<PubkeyRelays> bobIn(
    GossipRelayDirectory directory, {
    Future<void>? cancelled,
  }) async => (await directory.resolve(
    {bob},
    direction: .inbox,
    cancelled: cancelled,
  )).byPubkey[bob]!;

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

  test('asks the discovery relays and keeps the signed event', () async {
    final event = listOf(bob, 'wss://b.test');
    query.answers[bob] = event;
    final relays = await bobIn(
      directory(
        using: discovery(
          relays: ['$_indexer/', 'junk', 'wss://blocked.test'],
          blocked: {'wss://blocked.test'},
        ),
      ),
    );

    expect(relays.status, RelayListStatus.found);
    expect(relays.declaredUrls, ['wss://b.test']);
    expect((relays.isStale, relays.checkedAt), (false, now));
    expect(query.sent.single.relays, {_indexer});
    expect(query.sent.single.kinds, [Nip65.kKind]);
    expect(store.saved.single, same(event));
  });

  test('a current list is not looked up again, an aged one is', () async {
    query.answers[bob] = listOf(bob, 'wss://old.test');
    final subject = directory();
    await bobIn(subject);
    await bobIn(subject);
    expect(query.sent, hasLength(1));

    now = now.add(const Duration(hours: 7));
    query.answers[bob] = listOf(bob, 'wss://new.test', createdAt: 1800000000);
    expect((await bobIn(subject)).declaredUrls, ['wss://new.test']);
    expect(query.sent, hasLength(2));
  });

  test('a cached list is used, stale, when nobody answers', () async {
    final cached = MemoryRelayLists([listOf(bob, 'wss://cached.test')]);
    query.complete = false;
    final relays = await bobIn(
      directory(
        using: discovery(into: cached),
        over: cached,
      ),
    );

    expect(relays.status, RelayListStatus.found);
    expect(relays.declaredUrls, ['wss://cached.test']);
    expect((relays.isStale, relays.checkedAt), (true, null));
  });

  test('an outdated list is not waited for if it is accepted', () async {
    store.events.add(listOf(bob, 'wss://old.test'));
    final using = directory();
    Future<PubkeyRelays> relaysOf(String pubkey) async => (await using.resolve(
      {pubkey},
      direction: .inbox,
      acceptsOutdated: true,
    )).byPubkey[pubkey]!;

    query
      ..hold = true
      ..answers[bob] = listOf(bob, 'wss://new.test', createdAt: 1700000001)
      ..answers[alice] = listOf(alice, 'wss://a.test');
    final relays = await relaysOf(bob);
    expect(relays.declaredUrls, ['wss://old.test']);
    expect(relays.isStale, isTrue);
    expect(query.sent, hasLength(1));

    var isFound = false;
    final missing = relaysOf(alice)..then((_) => isFound = true).ignore();
    await settle();
    expect(isFound, isFalse);

    query.releaseAll();
    expect((await missing).declaredUrls, ['wss://a.test']);
    await settle();
    final current = await relaysOf(bob);
    expect(current.declaredUrls, ['wss://new.test']);
    expect(current.isStale, isFalse);
  });

  test('an older list from a relay does not replace the cached one', () async {
    final cached = MemoryRelayLists([
      listOf(bob, 'wss://cached.test', createdAt: 1800000000),
    ]);
    query.answers[bob] = listOf(bob, 'wss://older.test');
    final relays = await bobIn(
      directory(
        using: discovery(into: cached),
        over: cached,
      ),
    );
    expect(relays.declaredUrls, ['wss://cached.test']);
    expect(relays.isStale, isFalse);
  });

  test('only a complete answer proves absence, for a while', () async {
    final subject = directory();
    expect((await bobIn(subject)).status, RelayListStatus.absent);
    await bobIn(subject);
    expect(query.sent, hasLength(1));

    now = now.add(const Duration(minutes: 6));
    query.complete = false;
    expect((await bobIn(subject)).status, RelayListStatus.unknown);
    expect(query.sent, hasLength(2));

    await bobIn(subject);
    expect(query.sent, hasLength(2), reason: 'the failure is recent');
    now = now.add(const Duration(minutes: 2));
    query.complete = true;
    expect((await bobIn(subject)).status, RelayListStatus.absent);
    expect(query.sent, hasLength(3));
  });

  test('a list found counts as answered even if a relay failed', () async {
    query
      ..complete = false
      ..answers[bob] = listOf(bob, 'wss://b.test');
    final relays = await bobIn(directory());
    expect(relays.isStale, isFalse);
  });

  test('without an allowed discovery relay nothing is asked', () async {
    final relays = await bobIn(
      directory(using: discovery(blocked: {_indexer})),
    );
    expect(relays.status, RelayListStatus.unknown);
    expect(query.sent, isEmpty);
  });

  test('overlapping lookups share queries', () async {
    query.hold = true;
    final subject = directory();
    final first = subject.resolve({alice, bob}, direction: .inbox);
    final second = subject.resolve({bob, carol}, direction: .outbox);
    await settle();
    expect(query.sent.map((sent) => sent.pubkeys), [
      [alice, bob],
      [carol],
    ]);

    query.releaseAll();
    expect((await first).isComplete, isTrue);
    expect((await second).isComplete, isTrue);
  });

  test('batches are bounded in size and in number at once', () async {
    query.hold = true;
    final pubkeys = {
      for (var i = 0; i < 7; i++) i.toRadixString(16).padLeft(64, '0'),
    };
    final result = directory().resolve(pubkeys, direction: .inbox);
    await settle();
    expect(query.sent.map((sent) => sent.pubkeys.length), [2, 2]);

    query
      ..hold = false
      ..releaseAll();
    expect((await result).isComplete, isTrue);
    expect(query.sent.map((sent) => sent.pubkeys.length), [2, 2, 2, 1]);
  });

  test('a lookup that stops waiting keeps what has arrived', () async {
    query
      ..hold = true
      ..answers[bob] = listOf(bob, 'wss://b.test');
    final leave = Completer<void>();
    final lookup = bobIn(directory(), cancelled: leave.future);
    await settle();
    leave.complete();

    final relays = await lookup;
    expect(relays.status, RelayListStatus.found);
    expect(relays.declaredUrls, ['wss://b.test']);
  });

  test('a query runs on after its lookups stop waiting', () async {
    query.hold = true;
    final subject = directory();
    final leaves = [Completer<void>(), Completer<void>()];
    final lookups = [
      for (final leave in leaves) bobIn(subject, cancelled: leave.future),
    ];
    await settle();
    for (final leave in leaves) {
      leave.complete();
    }
    for (final lookup in lookups) {
      expect((await lookup).status, RelayListStatus.unknown);
    }
    await settle();
    expect(query.cancelled, 0);

    query.releaseAll();
    await settle();
    expect((await bobIn(subject)).status, RelayListStatus.absent);
    expect(query.sent, hasLength(1), reason: 'the late answer is used');
  });

  test('a query nobody waits for ends at its deadline', () async {
    query.hold = true;
    final using = discovery(timeout: const Duration(milliseconds: 50));
    final leave = Completer<void>();
    final lookup = bobIn(directory(using: using), cancelled: leave.future);
    await settle();
    leave.complete();
    await lookup;
    await settle();
    expect(query.cancelled, 0);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(query.cancelled, 1);
  });

  test('a lookup cancelled while the cache loads asks no relay', () async {
    final stuck = MemoryRelayLists([])..hangs = true;
    await bobIn(directory(over: stuck), cancelled: Future.value());
    await settle();
    expect(query.sent, isEmpty);
  });

  test('the waiting queries of a cancelled lookup still run', () async {
    query.hold = true;
    final leave = Completer<void>();
    final lookup = directory().resolve(
      {for (var i = 0; i < 9; i++) i.toRadixString(16).padLeft(64, '0')},
      direction: .inbox,
      cancelled: leave.future,
    );
    await settle();
    leave.complete();
    await lookup;
    await settle();
    expect(query.sent, hasLength(2));

    query.hold = false;
    query.releaseAll();
    await settle();
    expect(query.sent, hasLength(5));
    expect(query.cancelled, 0);
  });

  test('disposing ends all queries and starts no others', () async {
    query.hold = true;
    query.answers[alice] = listOf(alice, 'wss://a.test');
    final using = discovery(batchSize: 1, maxConcurrentQueries: 1);
    final lookup = using.refresh({alice, bob}, contactLists: false);
    await settle();
    expect(query.sent, hasLength(1));

    using.dispose();
    final found = await lookup.timeout(const Duration(seconds: 1));
    expect(found.map((event) => event.pubKey), [alice]);
    await settle();
    expect(query.cancelled, 1);
    expect(await using.refresh({carol}, contactLists: false), isEmpty);
    using.dispose();
    expect(query.sent, hasLength(1));
  });

  test('a lookup ends at its deadline with what has arrived', () async {
    query
      ..hold = true
      ..answers[bob] = listOf(bob, 'wss://b.test');
    final using = discovery(timeout: const Duration(milliseconds: 50));
    final result = await directory(using: using)
        .resolve({alice, bob}, direction: .inbox);

    expect(result.byPubkey[bob]!.declaredUrls, ['wss://b.test']);
    expect(result.byPubkey[alice]!.status, RelayListStatus.unknown);
    expect(result.isComplete, isFalse);
    await settle();
    expect(query.cancelled, 1);
    expect(store.saved, hasLength(1));

    await directory(using: using).resolve({alice, bob}, direction: .inbox);
    expect(query.sent, hasLength(1), reason: 'both were just asked for');
  });

  test('kind 3 is only asked for when it counts', () async {
    query.answers[bob] = contactList(bob, '{"wss://old.test":{"read":true}}');
    final relays = await bobIn(directory(useContactLists: true));
    expect(query.sent.single.kinds, [Nip65.kKind, ContactList.kKind]);
    expect(relays.declared.single.evidence, RelayEvidence.contactList);
  });

  test('events nobody asked for are dropped and end a flood', () async {
    query.flood = [
      listOf(alice, 'wss://evil.test'),
      Nip01Event(pubKey: bob, kind: 1, tags: const [], content: ''),
      listOf(bob, 'wss://late.test'),
    ];
    final relays = await bobIn(directory());
    expect(relays.status, RelayListStatus.unknown);
    expect(store.saved, isEmpty);
    expect(query.cancelled, 1);
  });

  test('failing ports leave the lookup unresolved, not broken', () async {
    query.throws = true;
    expect((await bobIn(directory())).status, RelayListStatus.unknown);

    query
      ..throws = false
      ..failsMidway = true;
    expect((await bobIn(directory())).status, RelayListStatus.unknown);

    query
      ..failsMidway = false
      ..answers[bob] = listOf(bob, 'wss://b.test');
    final full = MemoryRelayLists([], failsToSave: true);
    final relays = await bobIn(
      directory(
        using: discovery(into: full),
        over: full,
      ),
    );
    expect(relays.declaredUrls, ['wss://b.test']);
  });

  test('failing to store lists does not change the answers', () async {
    for (final old in [
      <Nip01Event>[],
      [listOf(bob, 'wss://old.test')],
    ]) {
      final full = MemoryRelayLists(old, failsToSave: true);
      query.answers[bob] = listOf(bob, 'wss://new.test', createdAt: 1800000000);
      final subject = directory(
        using: discovery(into: full),
        over: full,
      );
      for (var i = 0; i < 2; i++) {
        final relays = await bobIn(subject);
        expect(relays.declaredUrls, ['wss://new.test']);
        expect(relays.isStale, isFalse);
      }

      query
        ..complete = false
        ..answers.clear();
      final offline = await bobIn(subject);
      expect(offline.declaredUrls, old.isEmpty ? isEmpty : ['wss://old.test']);
      expect(
        offline.status,
        old.isEmpty ? RelayListStatus.unknown : RelayListStatus.found,
      );
      expect(offline.isStale, old.isNotEmpty);
      query.complete = true;
    }
  });

  test('kind 3 from relays does not outdate a cached NIP-65 list', () async {
    store.events.add(listOf(bob, 'wss://b.test', createdAt: 1000));
    query.answers[bob] = contactList(bob, '{"wss://old.test":{"read":true}}');
    final subject = directory(useContactLists: true);
    for (var i = 0; i < 2; i++) {
      final relays = await bobIn(subject);
      expect(relays.declaredUrls, ['wss://b.test']);
      expect(relays.isStale, isFalse);
    }
    expect(query.sent, hasLength(1));
  });

  test('a list the cache lost is not reported absent', () async {
    query.answers[bob] = listOf(bob, 'wss://b.test');
    final subject = directory();
    await bobIn(subject);
    store.failsToLoad = true;
    query.complete = false;
    query.answers.clear();
    expect((await bobIn(subject)).status, RelayListStatus.unknown);
    expect(query.sent, hasLength(2));
  });

  test('a stuck cache does not block later queries', () async {
    final stuck = MemoryRelayLists([])..hangs = true;
    query.answers[bob] = listOf(bob, 'wss://b.test');
    final using = discovery(
      into: stuck,
      maxConcurrentQueries: 1,
      timeout: const Duration(milliseconds: 50),
    );
    final subject = directory(using: using);
    expect((await bobIn(subject)).declaredUrls, ['wss://b.test']);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final result = await subject.resolve({alice}, direction: .inbox);
    expect(result.byPubkey[alice]!.status, RelayListStatus.absent);
  });

  test('limits below one still let lookups finish', () async {
    final using = discovery(batchSize: 0, maxConcurrentQueries: 0);
    final relays = await bobIn(directory(using: using));
    expect(relays.status, RelayListStatus.absent);
  });

  test('the memory of past lookups is bounded', () async {
    final subject = directory(using: discovery(maxRemembered: 1));
    await subject.resolve({alice, bob}, direction: .inbox);
    await subject.resolve({alice, bob}, direction: .inbox);
    expect(query.sent.map((sent) => sent.pubkeys), [
      [alice, bob],
      [alice],
    ]);
  });
}

typedef _Sent = ({List<String> pubkeys, List<int> kinds, Set<String> relays});

class _FakeQuery implements RelayListQuery {
  final Map<String, Nip01Event> answers = {};
  final List<_Sent> sent = [];
  final List<void Function()> _held = [];
  List<Nip01Event>? flood;
  bool complete = true;
  bool hold = false;
  bool throws = false;
  bool failsMidway = false;
  int cancelled = 0;

  void releaseAll() {
    for (final release in _held.toList()) {
      release();
    }
    _held.clear();
  }

  @override
  RelayListAnswer fetch({
    required List<String> pubkeys,
    required List<int> kinds,
    required Set<String> relays,
    required Duration timeout,
  }) {
    sent.add((pubkeys: pubkeys, kinds: kinds, relays: relays));
    if (throws) throw StateError('no network');
    final events = StreamController<Nip01Event>();
    final done = Completer<bool>();
    void end() {
      if (done.isCompleted) return;
      done.complete(complete);
      events.close();
    }

    (flood ?? pubkeys.map((pubkey) => answers[pubkey]).nonNulls).forEach(
      events.add,
    );
    if (failsMidway) events.addError(StateError('connection lost'));
    hold ? _held.add(end) : end();
    return RelayListAnswer(
      events: events.stream,
      isComplete: done.future,
      cancel: () {
        cancelled++;
        end();
      },
    );
  }
}
