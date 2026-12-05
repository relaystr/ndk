import 'dart:async';

import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';
import 'package:test/test.dart';

import '../../mocks/mock_relay.dart';

/// Verifier that takes [delay] per event without blocking the thread, like
/// one running in an isolate. Records when each call started.
class _SlowCountingVerifier implements EventVerifier {
  final Duration delay;
  final List<DateTime> starts = [];

  _SlowCountingVerifier(this.delay);

  @override
  Future<bool> verify(Nip01Event event) async {
    starts.add(DateTime.now());
    await Future.delayed(delay);
    return true;
  }
}

/// Verifier that blocks the thread for [cost] per event, like bip340 on web
/// where there are no isolates to run it on.
class _BlockingVerifier implements EventVerifier {
  final Duration cost;
  final Stopwatch clock;
  final List<Duration> starts = [];

  _BlockingVerifier(this.cost, this.clock);

  @override
  Future<bool> verify(Nip01Event event) async {
    starts.add(clock.elapsed);
    final sw = Stopwatch()..start();
    while (sw.elapsed < cost) {}
    return true;
  }
}

Map<KeyPair, Nip01Event> _textNotes(int count) {
  final notes = <KeyPair, Nip01Event>{};
  for (var i = 0; i < count; i++) {
    final key = Bip340.generatePrivateKey();
    notes[key] = Nip01Event(
      kind: Nip01Event.kTextNodeKind,
      pubKey: key.publicKey,
      content: "note $i",
      tags: [],
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
  }
  return notes;
}

Future<Ndk> _ndkWithRelay(
  EventVerifier verifier,
  int notes, {
  bool fetchedRangesEnabled = false,
}) async {
  final relay = MockRelay(name: "relay");
  await relay.startServer();
  addTearDown(relay.stopServer);
  relay.textNotes = _textNotes(notes);

  final ndk = Ndk(
    NdkConfig(
      eventVerifier: verifier,
      cache: MemCacheManager(),
      engine: NdkEngine.RELAY_SETS,
      bootstrapRelays: [relay.url],
      fetchedRangesEnabled: fetchedRangesEnabled,
    ),
  );
  addTearDown(ndk.destroy);
  await ndk.relays.seedRelaysConnected;
  return ndk;
}

// https://github.com/relaystr/ndk/issues/391
void main() {
  test('verification stops once the request times out', () async {
    final verifier = _SlowCountingVerifier(Duration(milliseconds: 300));
    final ndk = await _ndkWithRelay(verifier, 500);

    DateTime? timedOutAt;
    final response = ndk.requests.query(
      filters: [
        Filter(kinds: [Nip01Event.kTextNodeKind]),
      ],
      timeout: Duration(milliseconds: 500),
      timeoutCallbackUserFacing: () => timedOutAt = DateTime.now(),
    );
    await response.future;
    // give any leftover verification time to run
    await Future.delayed(Duration(seconds: 2));

    expect(timedOutAt, isNotNull, reason: 'request should time out');
    final startedAfterTimeout = verifier.starts
        .where((s) => s.isAfter(timedOutAt!))
        .length;
    expect(
      startedAfterTimeout,
      0,
      reason: 'started ${verifier.starts.length} verifications in total',
    );
  });

  test('timeout fires on time while verification blocks the thread', () async {
    final clock = Stopwatch();
    final verifier = _BlockingVerifier(Duration(milliseconds: 20), clock);
    // 200 events at 20ms each would block for 4s without yielding
    final ndk = await _ndkWithRelay(verifier, 200);

    clock.start();
    Duration? timedOutAt;
    final response = ndk.requests.query(
      filters: [
        Filter(kinds: [Nip01Event.kTextNodeKind]),
      ],
      timeout: Duration(milliseconds: 500),
      timeoutCallbackUserFacing: () => timedOutAt = clock.elapsed,
    );
    await response.future;
    await Future.delayed(Duration(milliseconds: 500));

    expect(timedOutAt, isNotNull, reason: 'request should time out');
    expect(
      timedOutAt!.inMilliseconds,
      lessThan(1000),
      reason: 'timeout must not wait for every event to be verified',
    );
    final startedAfterTimeout = verifier.starts
        .where((s) => s > timedOutAt!)
        .length;
    expect(
      startedAfterTimeout,
      0,
      reason: 'started ${verifier.starts.length} verifications in total',
    );
  });

  test('a timed out request whose events were not all verified records no '
      'fetched range', () async {
    final verifier = _SlowCountingVerifier(Duration(milliseconds: 300));
    final ndk = await _ndkWithRelay(verifier, 500, fetchedRangesEnabled: true);

    final filter = Filter(kinds: [Nip01Event.kTextNodeKind]);
    var timedOut = false;
    final response = ndk.requests.query(
      filter: filter,
      timeout: Duration(milliseconds: 500),
      timeoutCallbackUserFacing: () => timedOut = true,
    );
    final events = await response.future;
    await Future.delayed(Duration(milliseconds: 500));

    expect(timedOut, isTrue, reason: 'request should time out');
    expect(events.length, lessThan(500), reason: 'some events were dropped');
    // the dropped events were never stored, so no range may claim them
    expect(await ndk.fetchedRanges.getForFilter(filter), isEmpty);
  });
}
