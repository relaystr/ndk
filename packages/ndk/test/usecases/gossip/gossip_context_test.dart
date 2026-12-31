import 'dart:async';

import 'package:ndk/data_layer/repositories/cache_manager/mem_cache_manager.dart';
import 'package:ndk/domain_layer/usecases/gossip/gossip_context.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_discovery.dart';
import 'package:ndk/entities.dart';
import 'package:ndk_core/domain_layer/entities/relay_health.dart';
import 'package:test/test.dart';

import 'gossip_fixtures.dart';

class _BrokenEvents implements KnownEvents {
  @override
  Future<List<Nip01Event>> load(Set<String> ids) async =>
      throw StateError('cache is broken');
}

class _NoQuery implements RelayListQuery {
  @override
  RelayListAnswer fetch({
    required List<String> pubkeys,
    required List<int> kinds,
    required Set<String> relays,
    required Duration timeout,
  }) => RelayListAnswer(
    events: const Stream.empty(),
    isComplete: Future.value(true),
    cancel: () {},
  );
}

void main() {
  final never = Completer<void>().future;

  AttachableGossipContext contextWith({
    bool Function(String relayUrl)? isAllowed,
    bool allowLocalRelays = false,
    Iterable<String> discoveryRelays = const [
      'wss://indexer.test/',
      'wss://no.test',
      'junk',
    ],
    Map<String, Map<String, ReadWriteMarker>> configuredRelays = const {},
  }) => AttachableGossipContext(
    discoveryRelays: discoveryRelays,
    configuredRelays: configuredRelays,
    allowLocalRelays: allowLocalRelays,
    useContactLists: false,
    lookupTimeout: const Duration(seconds: 1),
    isAllowed: isAllowed,
  );

  GossipServices services({
    Iterable<String> fallbackRelays = const [
      'wss://fallback.test/',
      'wss://blocked.test',
    ],
  }) => GossipServices(
    relayLists: MemoryRelayLists([
      relayList(alice, [
        ['r', 'wss://a.test'],
        ['r', 'wss://blocked.test'],
        ['r', 'ws://127.0.0.1:7777'],
      ]),
    ]),
    relayListQuery: _NoQuery(),
    knownEvents: _BrokenEvents(),
    relaySets: MemCacheManager(),
    fallbackRelays: fallbackRelays,
    isAllowed: (url) => url != 'wss://blocked.test',
    relayHealth: () => const {
      'wss://a.test': RelayHealth(successes: 1, failures: 0, isConnected: true),
    },
  );

  Future<List<String>> outboxesOf(AttachableGossipContext context) async {
    final result = await context.directory.resolve({
      alice,
    }, direction: RelayDirection.outbox);
    return [...?result.byPubkey[alice]?.declaredUrls];
  }

  test('knows nothing until it is attached, and again once detached', () async {
    final context = contextWith();
    Future<void> expectEmpty() async {
      expect(await outboxesOf(context), isEmpty);
      expect(await context.knownEvents.load({key(1)}), isEmpty);
      expect(context.fallbackRelays, isEmpty);
      expect(context.relayHealth, isEmpty);
    }

    await expectEmpty();
    final attached = services();
    context.attach(attached);
    expect(await outboxesOf(context), ['wss://a.test']);
    expect(context.fallbackRelays, ['wss://fallback.test']);
    expect(context.relayHealth, hasLength(1));

    context.detach(services());
    expect(await outboxesOf(context), isNotEmpty);
    context.detach(attached);
    await expectEmpty();
  });

  test('the application and the Ndk both can refuse a relay', () {
    final context = contextWith(isAllowed: (url) => url != 'wss://no.test')
      ..attach(services());
    expect(context.discoveryRelays, ['wss://indexer.test']);
    expect(context.isAllowed('wss://no.test'), isFalse);
    expect(context.isAllowed('wss://blocked.test'), isFalse);
    expect(context.isAllowed('wss://a.test'), isTrue);
  });

  test('only the application may name local relays', () async {
    const local = 'ws://127.0.0.1:7777';

    expect(await outboxesOf(contextWith()..attach(services())), [
      'wss://a.test',
    ]);
    for (final context in [
      contextWith(allowLocalRelays: true)..attach(services()),
      contextWith(discoveryRelays: [local])..attach(services()),
      contextWith()..attach(services(fallbackRelays: ['$local/'])),
    ]) {
      expect(await outboxesOf(context), ['wss://a.test', local]);
    }

    final configured = contextWith(
      configuredRelays: {
        alice: {local: ReadWriteMarker.readWrite},
      },
    )..attach(services());
    expect(await outboxesOf(configured), [local]);
    expect(configured.isAllowed('ws://127.0.0.1:8888'), isFalse);

    final refused = contextWith(
      allowLocalRelays: true,
      isAllowed: (url) => url != local,
    )..attach(services());
    expect(refused.isAllowed(local), isFalse);
  });

  test('a broken cache only means that no event is known', () async {
    expect(await _BrokenEvents().find({key(1)}, max: 5, ended: never), isEmpty);
  });
}
