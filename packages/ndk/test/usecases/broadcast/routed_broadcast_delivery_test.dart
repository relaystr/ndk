import 'package:ndk/domain_layer/usecases/broadcast/broadcast_sender.dart';
import 'package:ndk/domain_layer/usecases/broadcast/pending_broadcast_delivery.dart';
import 'package:ndk/domain_layer/usecases/broadcast/unresolved_broadcasts.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:test/test.dart';

import '../../mocks/mock_relay.dart';

final _alice = Bip340.generatePrivateKey();
final _bob = 'b' * 64;
final _carol = 'c' * 64;

void main() {
  late MemCacheManager cache;

  setUp(() => cache = MemCacheManager());

  Nip01Event note({int kind = 1, List<String> to = const []}) => Nip01Event(
    pubKey: _alice.publicKey,
    kind: kind,
    tags: [
      for (final pubkey in to) ['p', pubkey],
    ],
    content: 'note',
  );

  Nip01Event list(String pubkey, String relayUrl, String marker) => Nip01Event(
    pubKey: pubkey,
    kind: 10002,
    tags: [
      ['r', relayUrl, marker],
    ],
    content: '',
  );

  Future<Map<String, RelayDeliveryTarget>> targetsOf(Nip01Event event) async =>
      {
        for (final target in await cache.loadRelayDeliveryTargets(
          eventId: event.id,
        ))
          target.relayUrl: target,
      };

  group('retrying routed broadcasts', () {
    late MockRelay outbox;
    late MockRelay inbox;

    setUp(() async {
      outbox = MockRelay(name: 'outbox');
      inbox = MockRelay(name: 'inbox', rejectEventMessage: 'error: try again');
      for (final relay in [outbox, inbox]) {
        await relay.startServer();
        addTearDown(relay.stopServer);
      }
      await cache.saveEvents([
        list(_alice.publicKey, outbox.url, 'write'),
        list(_bob, inbox.url, 'read'),
      ]);
    });

    Ndk ndkWith({
      bool retryRoutedBroadcasts = true,
      bool loggedIn = true,
      Duration retryInterval = const Duration(seconds: 1),
    }) {
      final ndk = Ndk(
        NdkConfig(
          eventVerifier: Bip340EventVerifier(useIsolate: false),
          cache: cache,
          bootstrapRelays: const [],
          useBroadcastPipeline: true,
          broadcastRoutingPolicy: Gossip(
            allowLocalRelays: true,
            discoveryRelays: const [],
          ).broadcastRouting,
          retryRoutedBroadcasts: retryRoutedBroadcasts,
          pendingDeliveryRetryInterval: retryInterval,
        ),
      );
      addTearDown(ndk.destroy);
      if (loggedIn) {
        ndk.accounts.loginPrivateKey(
          pubkey: _alice.publicKey,
          privkey: _alice.privateKey!,
        );
      }
      return ndk;
    }

    Future<void> eventually(Future<bool> Function() condition) async {
      final deadline = DateTime.now().add(const Duration(seconds: 12));
      while (!await condition()) {
        if (DateTime.now().isAfter(deadline)) fail('did not happen in time');
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    test('an inbox that failed gets the event later, an outbox no second '
        'copy', () async {
      inbox.rejectFirstEventPublishes = 1;
      final ndk = ndkWith();
      final event = note(to: [_bob]);
      await ndk.broadcast.broadcast(nostrEvent: event).broadcastDoneFuture;

      final targets = await targetsOf(event);
      expect(targets.map((url, t) => MapEntry(url, (t.reason, t.state))), {
        outbox.url: (RelayDeliveryReason.authorWrite, RelayDeliveryState.acked),
        inbox.url: (
          RelayDeliveryReason.mentionRead,
          RelayDeliveryState.transientFailure,
        ),
      });
      await eventually(
        () async =>
            (await cache.loadEventDeliveryRecord(event.id))?.status ==
            EventDeliveryStatus.delivered,
      );
      expect(outbox.receivedEvents, hasLength(1));
      expect(inbox.receivedEvents.last.id, event.id);
    });

    test('a restart keeps it due, no signer is needed any more', () async {
      final event = note(to: [_bob]);
      inbox.rejectFirstEventPublishes = 1;
      final first = ndkWith(retryInterval: const Duration(minutes: 1));
      await first.broadcast.broadcast(nostrEvent: event).broadcastDoneFuture;
      await first.destroy();
      expect((await cache.loadEvent(event.id))?.sig, isNotNull);

      ndkWith(loggedIn: false);
      await eventually(
        () async =>
            (await targetsOf(event))[inbox.url]?.state ==
            RelayDeliveryState.acked,
      );
    });

    test('answers after an early completion are persisted too', () async {
      await inbox.stopServer();
      await inbox.startServer(delayResponse: const Duration(milliseconds: 500));
      final ndk = ndkWith(retryInterval: const Duration(minutes: 1));
      final event = note(to: [_bob]);
      final response = ndk.broadcast.broadcast(
        nostrEvent: event,
        considerDonePercent: 0.5,
      );
      expect(
        (await response.broadcastDoneFuture).where(
          (relay) => relay.broadcastSuccessful,
        ),
        hasLength(1),
      );
      await response.deliveryDone;
      await eventually(
        () async =>
            (await targetsOf(event))[inbox.url]?.state ==
            RelayDeliveryState.acked,
      );
      expect(inbox.receivedEvents, hasLength(1));
    });

    test('nothing is persisted unless asked for', () async {
      final off = ndkWith(retryRoutedBroadcasts: false);
      final event = note(to: [_bob]);
      await off.broadcast.broadcast(nostrEvent: event).broadcastDoneFuture;
      expect(await cache.loadEventDeliveryRecord(event.id), isNull);

      final on = ndkWith();
      await on.broadcast
          .broadcast(nostrEvent: event, retryDelivery: false)
          .broadcastDoneFuture;
      expect(await cache.loadEventDeliveryRecord(event.id), isNull);

      final ephemeral = note(kind: 20001);
      await on.broadcast.broadcast(nostrEvent: ephemeral).broadcastDoneFuture;
      expect(await cache.loadEventDeliveryRecord(ephemeral.id), isNull);
    });

    test('the identity and a block are respected by retries', () async {
      inbox.rejectFirstEventPublishes = 1;
      final ndk = ndkWith();
      final event = note(to: [_bob]);
      await ndk.broadcast
          .broadcast(nostrEvent: event, auth: const AuthPolicy.never())
          .broadcastDoneFuture;
      ndk.relays.globalState.blockedRelays.add(inbox.url);

      final targets = await targetsOf(event);
      expect(targets.values.map((target) => target.authCanonical).toSet(), {
        'never',
      });
      final received = inbox.receivedEvents.length;
      await Future<void>.delayed(const Duration(seconds: 7));
      expect(inbox.receivedEvents, hasLength(received));
    });

    test('a failure to sign reaches the caller', () async {
      final ndk = ndkWith();
      final response = ndk.broadcast.broadcast(
        nostrEvent: note(),
        customSigner: _FailingSigner(),
      );
      await expectLater(response.broadcastDoneFuture, throwsA('no signature'));
      expect(await cache.loadEventDeliveryRecords(), isEmpty);
    });
  });

  group('recipients without a known inbox', () {
    late DateTime now;
    late _PlanningSender sender;
    late PendingBroadcastDelivery pending;

    setUp(() {
      now = DateTime(2025);
      sender = _PlanningSender();
      pending = PendingBroadcastDelivery(
        eventStore: cache,
        eventDeliveryStore: cache,
        broadcastSender: sender,
        accounts: Accounts(const Bip340EventSignerFactory()),
        unresolvedBroadcasts: UnresolvedBroadcasts(now: () => now),
      );
    });

    Future<void> pass() => pending.retryDueDeliveries(
      connectedRelayUrls: () => const [],
      reconnectRelay: (_) async => false,
    );

    Future<void> publish(Nip01Event event) => pending.followRoutedBroadcast(
      NdkBroadcastResponse(
        publishEvent: event,
        broadcastDoneStream: const Stream.empty(),
        broadcastDoneFuture: Future.value(const []),
        deliveryUpdates: Stream.value(
          BroadcastDelivery(
            event: event,
            origin: BroadcastPlanOrigin.gossip,
            targets: [
              BroadcastTargetDelivery(
                BroadcastTarget(
                  relayUrl: 'wss://outbox.test',
                  reasons: const [
                    BroadcastTargetReason(BroadcastTargetRole.outbox),
                  ],
                ),
                const RelayPublishOutcome(RelayPublishStatus.accepted),
              ),
            ],
            unresolvedRecipients: [_bob, _carol],
            isFinal: true,
          ),
        ),
      ),
    );

    test('are looked up again, and only their inboxes are added', () async {
      final event = note(to: [_bob, _carol]).copyWith(sig: 'sig');
      await publish(event);
      await pass();
      expect(sender.planned, isEmpty);

      sender.targets = {
        'wss://outbox.test': [_outbox],
        'wss://new-outbox.test': [_outbox],
        'wss://bob.test': [_inbox(_bob)],
        'wss://somebody.test': [_inbox('d' * 64)],
      };
      now = now.add(const Duration(minutes: 1));
      await pass();
      expect(sender.planned, [event.id]);
      expect((await targetsOf(event)).keys.toSet(), {
        'wss://outbox.test',
        'wss://bob.test',
      });
      expect(
        (await cache.loadEventDeliveryRecord(event.id))?.status,
        EventDeliveryStatus.partiallyDelivered,
      );

      sender.targets = {
        'wss://bobs-second.test': [_inbox(_bob)],
        'wss://carol.test': [_inbox(_carol)],
      };
      now = now.add(const Duration(minutes: 5));
      await pass();
      expect((await targetsOf(event)).keys, contains('wss://carol.test'));
      expect(
        (await targetsOf(event)).keys,
        isNot(contains('wss://bobs-second.test')),
      );

      now = now.add(const Duration(hours: 1));
      await pass();
      expect(sender.planned, hasLength(2));
    });

    test('are forgotten with the delivery', () async {
      final event = note(to: [_bob]).copyWith(sig: 'sig');
      await publish(event);
      await cache.removeEventDeliveryRecord(event.id);
      now = now.add(const Duration(minutes: 1));
      await pass();
      expect(sender.planned, isEmpty);
    });
  });
}

const _outbox = BroadcastTargetReason(BroadcastTargetRole.outbox);
BroadcastTargetReason _inbox(String pubkey) =>
    BroadcastTargetReason(BroadcastTargetRole.inbox, pubkey: pubkey);

class _PlanningSender implements BroadcastSender {
  Map<String, List<BroadcastTargetReason>> targets = {};
  final List<String> planned = [];

  @override
  bool isEventInFlight(String eventId) => false;

  @override
  Future<BroadcastPlan?> plan(
    Nip01Event event, {
    AuthPolicy? auth,
    Iterable<Nip01Event> relatedEvents = const [],
  }) async {
    planned.add(event.id);
    return BroadcastPlan(
      broadcastId: 'b',
      planVersion: 'v',
      origin: BroadcastPlanOrigin.gossip,
      targets: [
        for (final MapEntry(key: url, value: reasons) in targets.entries)
          BroadcastTarget(relayUrl: url, reasons: reasons),
      ],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FailingSigner extends Bip340EventSigner {
  _FailingSigner() : super(privateKey: null, publicKey: _alice.publicKey);

  @override
  bool canSign() => true;

  @override
  Future<Nip01Event> sign(Nip01Event event) async => throw 'no signature';
}
