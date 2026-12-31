import 'package:test/test.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';

import '../../helpers/test_ndk.dart';
import '../../mocks/mock_event_verifier.dart';
import '../../mocks/mock_relay.dart';

void main() async {
  group('metadatas', () {
    KeyPair key0 = Bip340.generatePrivateKey();
    final Metadata network0Metadata = Metadata(
      pubKey: key0.publicKey,
      name: "network0",
    );
    network0Metadata.updatedAt = 100;

    final Metadata cache0Metadata = Metadata(
      pubKey: key0.publicKey,
      name: "cache0",
    );

    //? network last
    KeyPair key1 = Bip340.generatePrivateKey();
    final Metadata network1Metadata = Metadata(
      pubKey: key1.publicKey,
      name: "network1",
    );

    final Metadata cache1Metadata = Metadata(
      pubKey: key1.publicKey,
      name: "cache1",
    );
    cache1Metadata.updatedAt = 100;

    late MockRelay relay0;
    late Ndk ndk;

    setUp(() async {
      relay0 = MockRelay(name: "relay 0", explicitPort: 5096);
      await relay0.startServer(
        metadatas: {
          key0.publicKey: network0Metadata.toEvent(),
          key1.publicKey: network1Metadata.toEvent(),
        },
      );

      final cache = MemCacheManager();
      final NdkConfig config = NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: cache,
        bootstrapRelays: [relay0.url],
      );

      ndk = createTestNdk(config);

      await ndk.relays.seedRelaysConnected;
      await cache.saveEvent(cache0Metadata.toEvent());
      //cache.saveContactList(cache1ContactList);
    });

    tearDown(() async {
      await ndk.destroy();
      await relay0.stopServer();
    });

    test('metadata equal', () {
      expect(cache0Metadata, equals(cache0Metadata));
      expect(cache0Metadata, isNot(network0Metadata));
    });

    test('getMetadata - cache', () async {
      final rcvMetadata = await ndk.metadata.loadMetadata(key0.publicKey);

      // cache
      expect(rcvMetadata, isNotNull);
      expect(rcvMetadata!.pubKey, equals(cache0Metadata.pubKey));
      expect(rcvMetadata.name, equals(cache0Metadata.name));
    });

    test('getMetadata- network', () async {
      final rcvMetadata = await ndk.metadata.loadMetadata(
        key1.publicKey,
        forceRefresh: true,
      );

      // cache
      expect(rcvMetadata!.name, equals(network1Metadata.name));
    });

    test('getMetadatas - network', () async {
      final rcvMetadatas = await ndk.metadata.loadMetadatas([
        key0.publicKey,
        key1.publicKey,
      ], null);

      expect(rcvMetadatas.length, 2);
    });

    test('broadcast metadata', () async {
      ndk.accounts.loginPrivateKey(
        pubkey: key0.publicKey,
        privkey: key0.privateKey!,
      );
      Metadata metadata = Metadata(pubKey: key0.publicKey);
      await ndk.metadata.broadcastMetadata(metadata);

      Metadata? result = await ndk.metadata.loadMetadata(
        key0.publicKey,
        forceRefresh: true,
      );
      expect(result!.pubKey, metadata.pubKey);

      // NIP-01 replacement uses created_at (1s resolution); on a tie the
      // lower-id event wins. Wait so the second broadcast lands in a later
      // second and replaces deterministically.
      await Future.delayed(const Duration(seconds: 1));

      metadata.name = "my name";
      await ndk.metadata.broadcastMetadata(metadata);
      result = await ndk.metadata.loadMetadata(
        key0.publicKey,
        forceRefresh: true,
      );
      expect(result!.name, metadata.name);
    });
  });

  group('malformed profiles', () {
    final keys = List.generate(5, (_) => Bip340.generatePrivateKey());
    late MockRelay relay;
    late Ndk ndk;

    Future<void> start(Map<int, String> malformedContents) async {
      relay = MockRelay(name: 'malformed profiles');
      await relay.startServer(
        metadatas: {
          for (final (index, key) in keys.indexed)
            key.publicKey: Nip01Event(
              pubKey: key.publicKey,
              kind: Metadata.kKind,
              tags: [],
              content: malformedContents[index] ?? '{"name":"user$index"}',
              createdAt: 100,
            ),
        },
      );
      ndk = createTestNdk(
        NdkConfig(
          eventVerifier: MockEventVerifier(),
          cache: MemCacheManager(),
          bootstrapRelays: [relay.url],
        ),
      );
      await ndk.relays.seedRelaysConnected;
    }

    tearDown(() async {
      await ndk.destroy();
      await relay.stopServer();
    });

    test('loadMetadatas returns the profiles around them', () async {
      await start({0: '[]', 2: '{"name":42}', 3: 'not json'});
      final pubKeys = keys.map((key) => key.publicKey).toList();

      final fromNetwork = await ndk.metadata.loadMetadatas(pubKeys, null);
      final fromCache = await ndk.metadata.loadMetadatas(pubKeys, null);

      for (final loaded in [fromNetwork, fromCache]) {
        final names = {for (final m in loaded) m.pubKey: m.name};
        expect(names, {
          pubKeys[0]: null,
          pubKeys[1]: 'user1',
          pubKeys[2]: null,
          pubKeys[3]: null,
          pubKeys[4]: 'user4',
        });
      }
    });

    test('broadcastMetadata replaces one that is not an object', () async {
      await start({0: '[]'});
      ndk.accounts.loginPrivateKey(
        pubkey: keys.first.publicKey,
        privkey: keys.first.privateKey!,
      );

      final broadcasted = await ndk.metadata.broadcastMetadata(
        Metadata(pubKey: keys.first.publicKey, name: 'repaired'),
      );

      expect(broadcasted.content, {'name': 'repaired'});
    });
  });
}
