import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../mocks/mock_relay.dart';

void main() {
  final keyPair = Bip340.generatePrivateKey();
  final signer = Bip340EventSigner(
    privateKey: keyPair.privateKey,
    publicKey: keyPair.publicKey,
  );

  Future<Nip01Event> sign(String content) => signer.sign(
    Nip01Event(
      kind: Nip01Event.kTextNodeKind,
      pubKey: keyPair.publicKey,
      content: content,
      tags: const [],
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    ),
  );

  test(
    'a forged copy from one relay does not suppress the genuine event',
    () async {
      final genuine = await sign('genuine');
      final forged = genuine.copyWith(sig: '0' * 128);

      final forgedRelay = MockRelay(name: 'forged relay', signEvents: false);
      final genuineRelay = MockRelay(name: 'genuine relay', signEvents: false);
      await forgedRelay.startServer(textNotes: {keyPair: forged});
      await genuineRelay.startServer(
        textNotes: {keyPair: genuine},
        delayResponse: const Duration(milliseconds: 300),
      );

      final ndk = Ndk(
        NdkConfig(
          eventVerifier: Bip340EventVerifier(useIsolate: false),
          cache: MemCacheManager(),
          engine: NdkEngine.RELAY_SETS,
          bootstrapRelays: [forgedRelay.url, genuineRelay.url],
          useRequestPipeline: true,
        ),
      );

      try {
        final response = ndk.requests.query(
          filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
          explicitRelays: [forgedRelay.url, genuineRelay.url],
          cacheRead: false,
        );

        final events = await response.stream.toList();
        expect(events.map((e) => e.content), ['genuine']);
      } finally {
        await ndk.destroy();
        await forgedRelay.stopServer();
        await genuineRelay.stopServer();
      }
    },
  );

  test('records every relay that carried the same event as a source', () async {
    final event = await sign('shared');
    final relay1 = MockRelay(name: 'relay 1', signEvents: false);
    final relay2 = MockRelay(name: 'relay 2', signEvents: false);
    await relay1.startServer(textNotes: {keyPair: event});
    await relay2.startServer(textNotes: {keyPair: event});

    final cache = MemCacheManager();
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: Bip340EventVerifier(useIsolate: false),
        cache: cache,
        engine: NdkEngine.RELAY_SETS,
        bootstrapRelays: [relay1.url, relay2.url],
        useRequestPipeline: true,
      ),
    );

    try {
      final response = ndk.requests.query(
        filter: Filter(kinds: [Nip01Event.kTextNodeKind]),
        explicitRelays: [relay1.url, relay2.url],
        cacheRead: false,
        cacheWrite: true,
      );

      final events = await response.stream.toList();
      expect(events, hasLength(1));

      final sources = await cache.loadEventSources(event.id);
      expect(sources.toSet(), containsAll([relay1.url, relay2.url]));
    } finally {
      await ndk.destroy();
      await relay1.stopServer();
      await relay2.stopServer();
    }
  });
}
