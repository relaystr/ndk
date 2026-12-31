// The gossip API is what this sets up, and may still change.
// ignore_for_file: experimental_member_use
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';
import 'package:ndk_demo/gossip/gossip_demo.dart';
import 'package:ndk_demo/network/network_settings.dart';

import '../../../ndk/test/mocks/mock_relay.dart';

const _bothWays = ReadWriteMarker.readWrite;

class MockNetwork {
  final alice = Bip340.generatePrivateKey();
  final bob = Bip340.generatePrivateKey();
  late final Map<String, Nip01Event> followLists = {
    alice.publicKey: follows([bob.publicKey]),
  };
  final alicesOutbox = MockRelay(name: 'alices outbox');
  final bobsOutbox = MockRelay(name: 'bobs outbox');
  final bobsInbox = MockRelay(name: 'bobs inbox');
  final bootstrap = MockRelay(name: 'bootstrap');
  final indexer = MockRelay(name: 'indexer');
  late final Nip01Event bobsNote = _signed(bob, 'hello from bob', 1700000100);
  late final Nip01Event mention = _signed(
    alice,
    'hello bob',
    1700000200,
    tags: [
      ['p', bob.publicKey],
      ['e', bobsNote.id, '', 'root'],
    ],
  );

  /// A repost by Alice of [bobsNote], with [embedded] as its content.
  Nip01Event repost({
    String embedded = '',
    String? id,
    int createdAt = 1700000300,
  }) => _signed(
    alice,
    embedded,
    createdAt,
    kind: 6,
    tags: [
      ['e', id ?? bobsNote.id, ''],
      ['p', bob.publicKey],
    ],
  );

  /// A post by Alice that answers the one with the id [to].
  Nip01Event reply({required String to}) => _signed(
    alice,
    'a reply',
    1700000400,
    tags: [
      ['e', to, '', 'root'],
    ],
  );

  /// Makes Alice's outbox serve [events] too.
  void addToAlicesOutbox(List<Nip01Event> events) => alicesOutbox.textNotes = {
    ...?alicesOutbox.textNotes,
    for (final event in events) Bip340.generatePrivateKey(): event,
  };

  Nip01Event _signed(
    KeyPair key,
    String content,
    int createdAt, {
    int kind = 1,
    List<List<String>> tags = const [],
  }) {
    final event = Nip01Event(
      pubKey: key.publicKey,
      kind: kind,
      tags: tags,
      content: content,
      createdAt: createdAt,
    );
    return event.copyWith(sig: Bip340.sign(event.id, key.privateKey!));
  }

  Nip01Event follows(List<String> pubkeys) => _signed(
    alice,
    '',
    1700000000,
    kind: 3,
    tags: [
      for (final pubkey in pubkeys) ['p', pubkey],
    ],
  );

  /// What the indexer knows about the relays of everybody.
  late final Map<KeyPair, Nip65> relayLists = {
    alice: relayList(alice, {alicesOutbox.url: _bothWays}),
    bob: relayList(bob, {
      bobsOutbox.url: ReadWriteMarker.writeOnly,
      bobsInbox.url: ReadWriteMarker.readOnly,
    }),
  };

  Nip65 relayList(KeyPair key, Map<String, ReadWriteMarker> relays) =>
      Nip65(pubKey: key.publicKey, relays: relays, createdAt: 1700000000);

  Future<void> start() async {
    await alicesOutbox.startServer(
      textNotes: {alice: mention},
      contactLists: followLists,
    );
    await bobsOutbox.startServer(
      textNotes: {bob: bobsNote},
      metadatas: {
        bob.publicKey: _signed(bob, '{"name":"Bob"}', 1700000000, kind: 0),
      },
    );
    await bobsInbox.startServer(textNotes: {alice: mention});
    await bootstrap.startServer();
    await indexer.startServer(
      metadatas: {
        alice.publicKey: _signed(
          alice,
          '{"display_name":"Alice"}',
          1700000000,
          kind: 0,
        ),
      },
      nip65s: relayLists,
    );
  }

  Future<void> stop() => Future.wait([
    for (final relay in [
      alicesOutbox,
      bobsOutbox,
      bobsInbox,
      bootstrap,
      indexer,
    ])
      relay.stopServer(),
  ]);

  /// An `Ndk` set up like the one of the app, and the gossip it routes with.
  (Ndk, Gossip) app({
    Account? account,
    NetworkSettings settings = const NetworkSettings(),
  }) {
    final gossip = settings
        .copyWith(usePipelines: true)
        .createGossip(discoveryRelays: [indexer.url], allowLocalRelays: true)!;
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: Bip340EventVerifier(useIsolate: false),
        cache: MemCacheManager(),
        bootstrapRelays: [bootstrap.url],
        useRequestPipeline: true,
        useBroadcastPipeline: true,
        requestRoutingPolicy: gossip.requestRouting,
        broadcastRoutingPolicy: gossip.broadcastRouting,
        retryRoutedBroadcasts: true,
      ),
    );
    if (account != null) login(ndk, account);
    return (ndk, gossip);
  }

  void login(Ndk ndk, Account account) => account.signer.canSign()
      ? ndk.accounts.loginExternalSigner(signer: account.signer)
      : ndk.accounts.loginPublicKey(pubkey: account.pubkey);

  GossipDemo demo(
    Ndk ndk,
    Gossip gossip, {
    NetworkSettings settings = const NetworkSettings(),
  }) => GossipDemo(
    ndk: ndk,
    gossip: gossip,
    discoveryRelays: [indexer.url],
    useSuggestedRelays: settings.useSuggestedRelays,
    timeout: const Duration(seconds: 3),
  );

  Account get alicesAccount => Account(
    type: AccountType.privateKey,
    pubkey: alice.publicKey,
    signer: Bip340EventSigner(
      privateKey: alice.privateKey,
      publicKey: alice.publicKey,
    ),
  );
}
