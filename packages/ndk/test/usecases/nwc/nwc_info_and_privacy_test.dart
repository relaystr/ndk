import 'dart:async';

import 'package:ndk/domain_layer/usecases/nwc/nostr_wallet_connect_uri.dart';
import 'package:ndk/domain_layer/usecases/nwc/nwc.dart';
import 'package:ndk/ndk.dart';
import 'package:test/test.dart';

Nip01Event _info(int createdAt) => Nip01Event(
  pubKey: 'a' * 64,
  kind: 13194,
  tags: const [],
  content: 'get_info',
  createdAt: createdAt,
);

void main() {
  test('NWC URI toString never shows the secret', () {
    final uri = NostrWalletConnectUri(
      walletPubkey: 'b' * 64,
      relays: const ['wss://relay.example'],
      secret: 'c' * 64,
    );
    expect(uri.toString(), isNot(contains('c' * 64)));
    expect(uri.toString(), contains('b' * 64));
  });

  test('info lookup returns once one relay answered', () async {
    // A relay that never answers keeps the stream open.
    final events = StreamController<Nip01Event>();
    var closed = false;
    final result = firstInfoEvents(
      events.stream,
      grace: const Duration(milliseconds: 20),
      onDone: () async => closed = true,
    );
    events.add(_info(100));
    events.add(_info(200));
    final found = await result.timeout(const Duration(seconds: 1));
    expect(found.first.createdAt, 200, reason: 'newest copy first');
    expect(closed, isTrue);
    await events.close();
  });

  test('info lookup ends empty when every relay ends without it', () async {
    final events = StreamController<Nip01Event>();
    final result = firstInfoEvents(events.stream);
    await events.close();
    expect(await result, isEmpty);
  });
}
