import 'dart:async';

import 'package:ndk_core/data_layer/models/nip_01_event_model.dart';
import 'package:ndk/data_layer/repositories/cache_manager/mem_cache_manager.dart';
import 'package:ndk_core/domain_layer/entities/broadcast_response.dart';
import 'package:ndk_core/domain_layer/entities/broadcast_state.dart';
import 'package:ndk/domain_layer/entities/event_cache_records.dart';
import 'package:ndk_core/domain_layer/entities/global_state.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/pending_signer_request.dart';
import 'package:ndk_core/domain_layer/entities/account.dart';
import 'package:ndk_core/domain_layer/entities/auth_policy.dart';
import 'package:ndk_core/data_layer/repositories/signers/bip340_event_signer.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip01/key_pair.dart';
import 'package:ndk_core/domain_layer/entities/signer_request_rejected_exception.dart';
import 'package:ndk_core/domain_layer/repositories/event_signer.dart';
import 'package:ndk/domain_layer/usecases/accounts/accounts.dart';
import 'package:ndk/domain_layer/usecases/broadcast/broadcast_sender.dart';
import 'package:ndk/domain_layer/usecases/broadcast/pending_broadcast_delivery.dart';
import 'package:ndk_core/domain_layer/usecases/engines/network_engine.dart';
import 'package:test/test.dart';

void main() {
  group('PendingBroadcastDelivery', () {
    late _PausingCacheManager cacheManager;
    late RecordingBroadcastSender broadcast;
    late PendingBroadcastDelivery pendingDelivery;
    late Accounts accounts;
    late Nip01Event event;
    late List<String> reconnectAttempts;

    setUp(() async {
      cacheManager = _PausingCacheManager();
      broadcast = RecordingBroadcastSender(cacheManager: cacheManager);
      accounts = Accounts(_DummySignerFactory());
      pendingDelivery = PendingBroadcastDelivery(
        eventStore: cacheManager,
        eventDeliveryStore: cacheManager,
        broadcastSender: broadcast,
        accounts: accounts,
      );
      reconnectAttempts = [];
      event = Nip01Event(
        id: 'event-1',
        pubKey: 'pubkey',
        createdAt: 1700000000,
        kind: Nip01Event.kTextNodeKind,
        tags: const [],
        content: 'note',
        sig: 'sig',
      );

      await cacheManager.saveEvent(event);
      await cacheManager.saveEventDeliveryRecord(
        EventDeliveryRecord(
          eventId: event.id,
          status: EventDeliveryStatus.pending,
          createdAt: event.createdAt,
          updatedAt: event.createdAt,
        ),
      );
    });

    tearDown(() async {
      await pendingDelivery.stop();
    });

    /// One event may be published to two relays under two identities, so the
    /// policy belongs to the relay target, not to the event.
    test('keeps one policy per relay for the same event', () async {
      final alice = Bip340.generatePrivateKey();
      final bob = Bip340.generatePrivateKey();

      Account accountOf(KeyPair k) => Account(
        pubkey: k.publicKey,
        type: AccountType.privateKey,
        signer: Bip340EventSigner(
          privateKey: k.privateKey!,
          publicKey: k.publicKey,
        ),
      );

      await pendingDelivery.enqueueSpecificRelayBroadcast(
        event: event,
        relayUrls: const ['wss://r1.example'],
        requiresInteractiveSigning: false,
        auth: AuthPolicy.require(accountOf(alice)),
      );
      await pendingDelivery.enqueueSpecificRelayBroadcast(
        event: event,
        relayUrls: const ['wss://r2.example'],
        requiresInteractiveSigning: false,
        auth: AuthPolicy.require(accountOf(bob)),
      );

      await pendingDelivery.flushForRelay('wss://r1.example');
      await pendingDelivery.flushForRelay('wss://r2.example');

      expect(
        broadcast.broadcastedAuth.map(
          (auth) => (auth as AuthPolicyRequire).account.pubkey,
        ),
        [alice.publicKey, bob.publicKey],
        reason: 'the second broadcast must not re-attribute the first',
      );
    });

    /// A signer never survives a restart, only the canonical policy does, so a
    /// retry has to find the account again or hold the delivery.
    group('auth policy across a restart', () {
      final signerKey = Bip340.generatePrivateKey();

      Account signable() => Account(
        pubkey: signerKey.publicKey,
        type: AccountType.privateKey,
        signer: Bip340EventSigner(
          privateKey: signerKey.privateKey!,
          publicKey: signerKey.publicKey,
        ),
      );

      Future<void> enqueueUnder(AuthPolicy auth) async {
        await pendingDelivery.enqueueSpecificRelayBroadcast(
          event: event,
          relayUrls: const ['wss://relay.example'],
          requiresInteractiveSigning: false,
          auth: auth,
        );
      }

      /// the same durable state seen by a process that never held the policy
      PendingBroadcastDelivery afterRestart() => PendingBroadcastDelivery(
        eventStore: cacheManager,
        eventDeliveryStore: cacheManager,
        broadcastSender: broadcast,
        accounts: accounts,
      );

      test('persists the canonical policy, never a signer', () async {
        await enqueueUnder(AuthPolicy.require(signable()));

        final targets = await cacheManager.loadRelayDeliveryTargets(
          eventId: event.id,
        );
        expect(targets.single.authCanonical, 'require:${signerKey.publicKey}');
      });

      test('never survives a restart, since it names nobody', () async {
        await enqueueUnder(const AuthPolicy.never());
        final restarted = afterRestart();
        addTearDown(restarted.stop);

        await restarted.flushForRelay('wss://relay.example');

        expect(broadcast.broadcastedAuth, [isA<AuthPolicyNever>()]);
      });

      test('rebuilds a named policy from a registered account', () async {
        await enqueueUnder(AuthPolicy.allow(signable()));
        accounts.addAccount(
          pubkey: signerKey.publicKey,
          type: AccountType.privateKey,
          signer: Bip340EventSigner(
            privateKey: signerKey.privateKey!,
            publicKey: signerKey.publicKey,
          ),
        );
        final restarted = afterRestart();
        addTearDown(restarted.stop);

        await restarted.flushForRelay('wss://relay.example');

        expect(broadcast.broadcastedAuth, [isA<AuthPolicyAllow>()]);
        expect(
          (broadcast.broadcastedAuth.single as AuthPolicyAllow).account.pubkey,
          signerKey.publicKey,
        );
      });

      test('holds a delivery whose identity no account can sign for', () async {
        await enqueueUnder(AuthPolicy.require(signable()));
        // the account was handed over, never registered, so a new process has
        // the pubkey and no way to sign as it
        final restarted = afterRestart();
        addTearDown(restarted.stop);

        await restarted.flushForRelay('wss://relay.example');

        expect(
          broadcast.broadcastedEvents,
          isEmpty,
          reason: 'sending it as anybody else is what require ruled out',
        );

        final targets = await cacheManager.loadRelayDeliveryTargets(
          eventId: event.id,
        );
        expect(targets.single.state, RelayDeliveryState.authRequired);
        expect(targets.single.nextRetryAt, isNull);
        expect(targets.single.lastError, contains(signerKey.publicKey));

        final record = await cacheManager.loadEventDeliveryRecord(event.id);
        expect(record?.status, EventDeliveryStatus.needsAction);
      });

      /// The flush reads its targets once, then awaits the cache per target. An
      /// ack landing in between drops the live policy, so the stale copy must
      /// not be acted on: parked over the ack, or sent again.
      Future<void> ackWhileFlushReads() async {
        final gate = cacheManager.pause = Completer<void>();
        final flush = pendingDelivery.flushForRelay('wss://relay.example');
        await cacheManager.paused.future;
        await pendingDelivery.persistSpecificRelayBroadcastResult(event, [
          RelayBroadcastResponse(
            relayUrl: 'wss://relay.example',
            okReceived: true,
            broadcastSuccessful: true,
          ),
        ]);
        gate.complete();
        await flush;
      }

      test('does not park a target acked while the flush reads it', () async {
        await enqueueUnder(AuthPolicy.allow(signable()));

        await ackWhileFlushReads();

        final [target] = await cacheManager.loadRelayDeliveryTargets(
          eventId: event.id,
        );
        expect(target.state, RelayDeliveryState.acked);
        final record = await cacheManager.loadEventDeliveryRecord(event.id);
        expect(record?.status, EventDeliveryStatus.delivered);
      });

      test('does not resend a target acked while the flush reads it', () async {
        await enqueueUnder(const AuthPolicy.never());

        await ackWhileFlushReads();

        expect(broadcast.broadcastedEvents, isEmpty);
        final [target] = await cacheManager.loadRelayDeliveryTargets(
          eventId: event.id,
        );
        expect(target.state, RelayDeliveryState.acked);
        expect(target.attemptCount, 1);
      });

      test('drops the live policy once every target settled', () async {
        // handed over, never registered, so it only exists in memory
        await enqueueUnder(AuthPolicy.require(signable()));

        await pendingDelivery.persistSpecificRelayBroadcastResult(event, [
          RelayBroadcastResponse(
            relayUrl: 'wss://relay.example',
            okReceived: true,
            broadcastSuccessful: true,
          ),
        ]);

        // a delivery revived after that has to rebuild the policy from the
        // target, so the handed-over identity is gone even in this process
        final settled = await cacheManager.loadRelayDeliveryTargets(
          eventId: event.id,
        );
        await cacheManager.saveRelayDeliveryTarget(
          settled.single.copyWith(state: RelayDeliveryState.pending),
        );
        await pendingDelivery.flushForRelay('wss://relay.example');

        expect(broadcast.broadcastedEvents, isEmpty);
        final targets = await cacheManager.loadRelayDeliveryTargets(
          eventId: event.id,
        );
        expect(targets.single.state, RelayDeliveryState.authRequired);
      });

      test('keeps the live policy while a target is still pending', () async {
        await enqueueUnder(AuthPolicy.require(signable()));

        await pendingDelivery.persistSpecificRelayBroadcastResult(event, [
          RelayBroadcastResponse(
            relayUrl: 'wss://relay.example',
            okReceived: false,
            broadcastSuccessful: false,
            msg: 'auth-required: please authenticate',
          ),
        ]);
        await pendingDelivery.flushForRelay('wss://relay.example');

        expect(broadcast.broadcastedAuth, [isA<AuthPolicyRequire>()]);
      });

      test('a parked delivery does not reconnect on every interval', () async {
        await enqueueUnder(AuthPolicy.require(signable()));
        final restarted = afterRestart();
        addTearDown(restarted.stop);
        await restarted.flushForRelay('wss://relay.example');

        // nothing about it changes on its own, so waking the relay for it would
        // only rewrite the same state every interval
        await restarted.retryDueDeliveries(
          connectedRelayUrls: () => const <String>[],
          reconnectRelay: (relayUrl) async {
            reconnectAttempts.add(relayUrl);
            return true;
          },
        );

        expect(reconnectAttempts, isEmpty);
        expect(broadcast.broadcastedEvents, isEmpty);
      });

      test(
        'a parked delivery becomes due again once an identity is named',
        () async {
          await enqueueUnder(AuthPolicy.require(signable()));
          final restarted = afterRestart();
          addTearDown(restarted.stop);
          await restarted.flushForRelay('wss://relay.example');

          accounts.addAccount(
            pubkey: signerKey.publicKey,
            type: AccountType.privateKey,
            signer: Bip340EventSigner(
              privateKey: signerKey.privateKey!,
              publicKey: signerKey.publicKey,
            ),
          );
          await restarted.enqueueSpecificRelayBroadcast(
            event: event,
            relayUrls: const ['wss://relay.example'],
            requiresInteractiveSigning: false,
            auth: AuthPolicy.require(signable()),
          );

          await restarted.retryDueDeliveries(
            connectedRelayUrls: () => const <String>[],
            reconnectRelay: (relayUrl) async {
              reconnectAttempts.add(relayUrl);
              return true;
            },
          );

          expect(reconnectAttempts, ['wss://relay.example']);
          expect(broadcast.broadcastedEvents, [event]);
        },
      );

      test('resumes once the event is broadcast with the account', () async {
        await enqueueUnder(AuthPolicy.require(signable()));
        final restarted = afterRestart();
        addTearDown(restarted.stop);
        await restarted.flushForRelay('wss://relay.example');
        expect(broadcast.broadcastedEvents, isEmpty);

        // the app hands the identity back by broadcasting the same event again
        await restarted.enqueueSpecificRelayBroadcast(
          event: event,
          relayUrls: const ['wss://relay.example'],
          requiresInteractiveSigning: false,
          auth: AuthPolicy.require(signable()),
        );
        await restarted.flushForRelay('wss://relay.example');

        expect(broadcast.broadcastedEvents, [event]);
        expect(broadcast.broadcastedAuth, [isA<AuthPolicyRequire>()]);
      });
    });

    test('does not rebroadcast permanent failures during due flush', () async {
      await cacheManager.saveRelayDeliveryTarget(
        RelayDeliveryTarget(
          eventId: event.id,
          relayUrl: 'wss://relay.example',
          reason: RelayDeliveryReason.explicit,
          state: RelayDeliveryState.permanentFailure,
          attemptCount: 1,
          lastAttemptAt: 1700000001,
        ),
      );

      await pendingDelivery.flushForRelay('wss://relay.example', onlyDue: true);

      expect(broadcast.broadcastedEvents, isEmpty);
    });

    group('a target that cannot be sent', () {
      const relayUrl = 'wss://relay.example';

      Future<void> addTarget(Nip01Event pending) async {
        await cacheManager.saveEvent(pending);
        await cacheManager.saveEventDeliveryRecord(
          EventDeliveryRecord(
            eventId: pending.id,
            createdAt: pending.createdAt,
            updatedAt: pending.createdAt,
          ),
        );
        await cacheManager.saveRelayDeliveryTarget(
          RelayDeliveryTarget(
            eventId: pending.id,
            relayUrl: relayUrl,
            reason: RelayDeliveryReason.explicit,
          ),
        );
      }

      // ids sort before event-1, so these targets are flushed first
      Nip01Event note({required String id, String? sig}) => Nip01Event(
        id: id,
        pubKey: 'pubkey',
        createdAt: 1700000000,
        kind: Nip01Event.kTextNodeKind,
        tags: const [],
        content: 'note',
        sig: sig,
      );

      test('is skipped while nobody is logged in to sign it', () async {
        await addTarget(note(id: 'event-0-unsigned'));
        await addTarget(event);

        await pendingDelivery.flushForRelay(relayUrl);

        expect(broadcast.broadcastedEvents, [event]);
      });

      test('does not abort the pass when its retry fails', () async {
        final failing = note(id: 'event-0-failing', sig: 'sig');
        broadcast.throwingEventIds.add(failing.id);
        await addTarget(failing);
        await addTarget(event);

        await pendingDelivery.flushForRelay(relayUrl);

        expect(broadcast.broadcastedEvents, [failing, event]);
      });
    });

    test(
      'persists a permanent result across relay URL spelling variants',
      () async {
        await cacheManager.saveRelayDeliveryTarget(
          RelayDeliveryTarget(
            eventId: event.id,
            relayUrl: 'wss://relay.example/',
            reason: RelayDeliveryReason.explicit,
          ),
        );

        await pendingDelivery.persistSpecificRelayBroadcastResult(event, [
          RelayBroadcastResponse(
            relayUrl: 'wss://relay.example',
            okReceived: true,
            broadcastSuccessful: false,
            msg: 'kind 1059 is not allowed on this relay',
          ),
        ]);

        final targets = await cacheManager.loadRelayDeliveryTargets(
          eventId: event.id,
        );
        expect(targets, hasLength(1));
        expect(targets.single.state, RelayDeliveryState.permanentFailure);
        expect(targets.single.nextRetryAt, isNull);
      },
    );

    test(
      'does not rebroadcast auth-required targets before next retry time',
      () async {
        final now = Nip01Event.secondsSinceEpoch();
        await cacheManager.saveRelayDeliveryTarget(
          RelayDeliveryTarget(
            eventId: event.id,
            relayUrl: 'wss://relay.example',
            reason: RelayDeliveryReason.explicit,
            state: RelayDeliveryState.authRequired,
            attemptCount: 1,
            lastAttemptAt: now,
            nextRetryAt: now + 60,
          ),
        );

        await pendingDelivery.flushForRelay(
          'wss://relay.example',
          onlyDue: true,
        );

        expect(broadcast.broadcastedEvents, isEmpty);
      },
    );

    test('rebroadcasts auth-required targets once they are due', () async {
      final now = Nip01Event.secondsSinceEpoch();
      await cacheManager.saveRelayDeliveryTarget(
        RelayDeliveryTarget(
          eventId: event.id,
          relayUrl: 'wss://relay.example',
          reason: RelayDeliveryReason.explicit,
          state: RelayDeliveryState.authRequired,
          attemptCount: 1,
          lastAttemptAt: now - 60,
          nextRetryAt: now - 1,
        ),
      );

      await pendingDelivery.flushForRelay('wss://relay.example', onlyDue: true);

      expect(broadcast.broadcastedEvents.map((e) => e.id), [event.id]);
    });

    test(
      'retries an unanswered replaceable event only once it is due',
      () async {
        const relayUrl = 'wss://relay.example';
        final article = Nip01Event(
          id: 'article-1',
          pubKey: 'pubkey',
          createdAt: 1700000000,
          kind: 30023,
          tags: const [
            ['d', 'article'],
          ],
          content: 'article',
          sig: 'sig',
        );
        await cacheManager.saveEvent(article);
        await pendingDelivery.enqueueSpecificRelayBroadcast(
          event: article,
          relayUrls: const [relayUrl],
          requiresInteractiveSigning: false,
        );
        Future<void> unansweredUntil(int nextRetryAt) =>
            cacheManager.saveRelayDeliveryTarget(
              RelayDeliveryTarget(
                eventId: article.id,
                relayUrl: relayUrl,
                reason: RelayDeliveryReason.explicit,
                state: RelayDeliveryState.attempting,
                attemptCount: 1,
                nextRetryAt: nextRetryAt,
              ),
            );
        final now = Nip01Event.secondsSinceEpoch();

        await unansweredUntil(now + 3600);
        await pendingDelivery.flushForRelay(relayUrl);
        expect(broadcast.broadcastedEvents, isEmpty);

        await unansweredUntil(now - 1);
        await pendingDelivery.flushForRelay(relayUrl);
        expect(broadcast.broadcastedEvents.map((e) => e.id), [article.id]);
      },
    );

    test('drops expired pending delivery instead of rebroadcasting', () async {
      final now = Nip01Event.secondsSinceEpoch();
      final expiredEvent = Nip01Event(
        id: 'event-expired',
        pubKey: 'pubkey',
        createdAt: now - 120,
        kind: Nip01Event.kTextNodeKind,
        tags: [
          ['expiration', '${now - 60}'],
        ],
        content: 'note',
        sig: 'sig',
      );
      await cacheManager.saveEvent(expiredEvent);
      await cacheManager.saveEventDeliveryRecord(
        EventDeliveryRecord(
          eventId: expiredEvent.id,
          status: EventDeliveryStatus.pending,
          createdAt: expiredEvent.createdAt,
          updatedAt: expiredEvent.createdAt,
        ),
      );
      await cacheManager.saveRelayDeliveryTarget(
        RelayDeliveryTarget(
          eventId: expiredEvent.id,
          relayUrl: 'wss://relay.example',
          reason: RelayDeliveryReason.explicit,
          state: RelayDeliveryState.transientFailure,
          attemptCount: 1,
          lastAttemptAt: now - 61,
          nextRetryAt: now - 1,
        ),
      );

      await pendingDelivery.flushForRelay('wss://relay.example', onlyDue: true);

      expect(broadcast.broadcastedEvents, isEmpty);
      expect(
        await cacheManager.loadEventDeliveryRecord(expiredEvent.id),
        isNull,
      );
      expect(
        await cacheManager.loadRelayDeliveryTargets(eventId: expiredEvent.id),
        isEmpty,
      );
    });

    test('periodic retry forces reconnect for disconnected relays with due targets', () async {
      final now = Nip01Event.secondsSinceEpoch();
      await cacheManager.saveRelayDeliveryTarget(
        RelayDeliveryTarget(
          eventId: event.id,
          relayUrl: 'wss://relay.example',
          reason: RelayDeliveryReason.explicit,
          state: RelayDeliveryState.pending,
          attemptCount: 0,
          lastAttemptAt: now - 60,
          nextRetryAt: now - 1,
        ),
      );

      await pendingDelivery.retryDueDeliveries(
        connectedRelayUrls: () => const <String>[],
        reconnectRelay: (relayUrl) async {
          reconnectAttempts.add(relayUrl);
          return true;
        },
      );

      expect(reconnectAttempts, ['wss://relay.example']);
      expect(broadcast.broadcastedEvents.map((e) => e.id), [event.id]);
    });

    for (final outcome in [
      (
        'accepted',
        true,
        RelayDeliveryState.acked,
        EventDeliveryStatus.delivered,
      ),
      (
        'invalid: bad event',
        false,
        RelayDeliveryState.permanentFailure,
        EventDeliveryStatus.failed,
      ),
      (
        'error: temporarily unavailable',
        false,
        RelayDeliveryState.transientFailure,
        EventDeliveryStatus.inProgress,
      ),
    ]) {
      test('persists retry result ${outcome.$1}', () async {
        const relay = 'wss://retry.example';
        await pendingDelivery.enqueueSpecificRelayBroadcast(
          event: event,
          relayUrls: const [relay],
          requiresInteractiveSigning: false,
          auth: const AuthPolicy.never(),
        );
        broadcast.responses = [
          RelayBroadcastResponse(
            relayUrl: relay,
            okReceived: true,
            broadcastSuccessful: outcome.$2,
            msg: outcome.$1,
          ),
        ];
        await pendingDelivery.flushForRelay(relay, onlyDue: true);
        final first = (await cacheManager.loadRelayDeliveryTargets(
          eventId: event.id,
        )).single;
        expect(first.state, outcome.$3);
        expect(first.attemptCount, 1);
        expect(first.lastAttemptAt, isNotNull);
        expect(first.authCanonical, 'never');
        expect(
          (await cacheManager.loadEventDeliveryRecord(event.id))!.status,
          outcome.$4,
        );
        await pendingDelivery.flushForRelay(relay, onlyDue: true);
        expect(
          broadcast.broadcastedEvents,
          hasLength(1),
          reason: 'terminal states and future retries must not resend',
        );
        if (outcome.$3 == RelayDeliveryState.transientFailure) {
          expect(first.nextRetryAt! - first.lastAttemptAt!, 5);
          await cacheManager.saveRelayDeliveryTarget(
            first.copyWith(nextRetryAt: Nip01Event.secondsSinceEpoch() - 1),
          );
          await pendingDelivery.flushForRelay(relay, onlyDue: true);
          final second = (await cacheManager.loadRelayDeliveryTargets(
            eventId: event.id,
          )).single;
          expect(second.attemptCount, 2);
          expect(second.nextRetryAt! - second.lastAttemptAt!, 15);
        } else {
          expect(first.nextRetryAt, isNull);
        }
      });
    }

    test('preserves an ephemeral initial attempt until it finishes', () async {
      final rpc = event.copyWith(kind: 23194);
      await cacheManager.saveEvent(rpc);
      await pendingDelivery.enqueueSpecificRelayBroadcast(
        event: rpc,
        relayUrls: const ['wss://rpc.example'],
        requiresInteractiveSigning: false,
      );
      broadcast.inFlightEventIds.add(rpc.id);
      await pendingDelivery.retryDueDeliveries(
        connectedRelayUrls: () => const [],
        reconnectRelay: (url) async {
          reconnectAttempts.add(url);
          return true;
        },
      );
      expect(reconnectAttempts, isEmpty);
      expect(await cacheManager.loadEventDeliveryRecord(rpc.id), isNotNull);
      expect(
        await cacheManager.loadRelayDeliveryTargets(eventId: rpc.id),
        hasLength(1),
      );
      broadcast.inFlightEventIds.clear();
      await pendingDelivery.retryDueDeliveries(
        connectedRelayUrls: () => const [],
        reconnectRelay: (url) async {
          reconnectAttempts.add(url);
          return true;
        },
      );
      expect(reconnectAttempts, isEmpty);
      expect(await cacheManager.loadEventDeliveryRecord(rpc.id), isNull);
      expect(await cacheManager.loadEvent(rpc.id), isNotNull);
    });

    for (final entryPoint in ['periodic', 'relay flush', 'signer reconnect']) {
      test('drops unsigned ephemeral before signing via $entryPoint', () async {
        final rpc = Nip01Event(
          id: 'unsigned-rpc',
          pubKey: 'remote-signer',
          kind: 23194,
          tags: const [],
          content: 'request',
        );
        final signer = _RemoteTestSigner(
          pubKey: rpc.pubKey,
          requiresSignerNetwork: true,
          transportRelayUrls: const ['wss://signer.example'],
          onSign: (event) async => event.copyWith(sig: 'unexpected'),
        );
        accounts.loginExternalSigner(signer: signer);
        await cacheManager.saveEvent(rpc);
        await pendingDelivery.enqueueSpecificRelayBroadcast(
          event: rpc,
          relayUrls: const ['wss://rpc.example'],
          requiresInteractiveSigning: true,
        );
        if (entryPoint == 'periodic') {
          await pendingDelivery.retryDueDeliveries(
            connectedRelayUrls: () => const [],
            reconnectRelay: (url) async {
              reconnectAttempts.add(url);
              return true;
            },
          );
        } else if (entryPoint == 'relay flush') {
          await pendingDelivery.flushForRelay('wss://rpc.example');
        } else {
          await pendingDelivery.retryInteractiveSigningForTransportRelay(
            'wss://signer.example',
          );
        }
        expect(reconnectAttempts, isEmpty);
        expect(signer.signCallCount, 0);
        expect(broadcast.broadcastedEvents, isEmpty);
        expect(await cacheManager.loadEventDeliveryRecord(rpc.id), isNull);
        expect(await cacheManager.loadEvent(rpc.id), isNotNull);
      });
    }

    for (final kind in [23194, 25195]) {
      for (final state in [
        RelayDeliveryState.pending,
        RelayDeliveryState.attempting,
        RelayDeliveryState.authRequired,
      ]) {
        test('drops stale RPC $kind $state before reconnecting', () async {
          final rpc = Nip01Event(
            id: 'rpc-$kind-${state.name}',
            pubKey: 'pubkey',
            kind: kind,
            tags: const [],
            content: 'request',
            sig: 'sig',
          );
          // Old saveToCache:false broadcasts still have serialized recovery
          // records; cleanup must work without a raw cached event too.
          await pendingDelivery.enqueueSpecificRelayBroadcast(
            event: rpc,
            relayUrls: const ['wss://rpc-1.example', 'wss://rpc-2.example'],
            requiresInteractiveSigning: false,
          );
          for (final relay in ['wss://rpc-1.example', 'wss://rpc-2.example']) {
            await cacheManager.saveRelayDeliveryTarget(
              RelayDeliveryTarget(
                eventId: rpc.id,
                relayUrl: relay,
                reason: RelayDeliveryReason.explicit,
                state: state,
              ),
            );
          }
          for (var cycle = 0; cycle < 3; cycle++) {
            await pendingDelivery.retryDueDeliveries(
              connectedRelayUrls: () => const [],
              reconnectRelay: (url) async {
                reconnectAttempts.add(url);
                return true;
              },
            );
          }
          expect(reconnectAttempts, isEmpty);
          expect(broadcast.broadcastedEvents, isEmpty);
          expect(await cacheManager.loadEventDeliveryRecord(rpc.id), isNull);
          expect(
            await cacheManager.loadRelayDeliveryTargets(eventId: rpc.id),
            isEmpty,
          );
          expect(
            await cacheManager.loadEvent(rpc.id),
            isNotNull,
            reason: 'discard retry metadata without deleting cached events',
          );
        });
      }
    }

    test(
      'purges ephemeral event and sidecars once delivery is complete',
      () async {
        final ephemeralEvent = Nip01Event(
          id: 'ephemeral-1',
          pubKey: 'pubkey',
          createdAt: 1700000000,
          kind: 21000,
          tags: const [],
          content: 'ephemeral note',
          sig: 'sig',
        );
        await cacheManager.saveEvent(ephemeralEvent);
        await cacheManager.saveEventDeliveryRecord(
          EventDeliveryRecord(
            eventId: ephemeralEvent.id,
            status: EventDeliveryStatus.pending,
            createdAt: ephemeralEvent.createdAt,
            updatedAt: ephemeralEvent.createdAt,
          ),
        );
        await cacheManager.saveRelayDeliveryTarget(
          RelayDeliveryTarget(
            eventId: ephemeralEvent.id,
            relayUrl: 'wss://relay.example',
            reason: RelayDeliveryReason.explicit,
            state: RelayDeliveryState.pending,
          ),
        );

        await pendingDelivery.persistSpecificRelayBroadcastResult(
          ephemeralEvent,
          [
            RelayBroadcastResponse(
              relayUrl: 'wss://relay.example',
              okReceived: true,
              broadcastSuccessful: true,
            ),
          ],
        );

        expect(await cacheManager.loadEvent(ephemeralEvent.id), isNull);
        expect(
          await cacheManager.loadEventDeliveryRecord(ephemeralEvent.id),
          isNull,
        );
        expect(
          await cacheManager.loadRelayDeliveryTargets(
            eventId: ephemeralEvent.id,
          ),
          isEmpty,
        );
      },
    );

    test('keeps ephemeral event cached while delivery is not yet terminal', () async {
      final ephemeralEvent = Nip01Event(
        id: 'ephemeral-auth',
        pubKey: 'pubkey',
        createdAt: 1700000000,
        kind: 21000,
        tags: const [],
        content: 'ephemeral awaiting auth',
        sig: 'sig',
      );
      await cacheManager.saveEvent(ephemeralEvent);
      await cacheManager.saveEventDeliveryRecord(
        EventDeliveryRecord(
          eventId: ephemeralEvent.id,
          status: EventDeliveryStatus.pending,
          createdAt: ephemeralEvent.createdAt,
          updatedAt: ephemeralEvent.createdAt,
        ),
      );
      await cacheManager.saveRelayDeliveryTarget(
        RelayDeliveryTarget(
          eventId: ephemeralEvent.id,
          relayUrl: 'wss://relay.example',
          reason: RelayDeliveryReason.explicit,
          state: RelayDeliveryState.pending,
        ),
      );

      // auth-required is a non-terminal outcome (status -> needsAction), so the
      // event and its delivery state must survive for a later auth-gated retry.
      await pendingDelivery.persistSpecificRelayBroadcastResult(
        ephemeralEvent,
        [
          RelayBroadcastResponse(
            relayUrl: 'wss://relay.example',
            okReceived: false,
            broadcastSuccessful: false,
            msg: 'auth-required: need to authenticate',
          ),
        ],
      );

      expect(await cacheManager.loadEvent(ephemeralEvent.id), isNotNull);
      final record = await cacheManager.loadEventDeliveryRecord(
        ephemeralEvent.id,
      );
      expect(record, isNotNull);
      expect(record!.status, EventDeliveryStatus.needsAction);
    });

    test('signs remote-signer events before broadcasting', () async {
      final unsignedEvent = Nip01Event(
        id: 'event-remote-sign',
        pubKey: 'remote-pubkey',
        createdAt: 1700000100,
        kind: Nip01Event.kTextNodeKind,
        tags: const [],
        content: 'needs signing',
      );
      final signer = _RemoteTestSigner(
        pubKey: unsignedEvent.pubKey,
        onSign: (event) async => event.copyWith(sig: 'remote-sig'),
      );
      accounts.loginExternalSigner(signer: signer);

      await cacheManager.saveEvent(unsignedEvent);
      await cacheManager.saveEventDeliveryRecord(
        EventDeliveryRecord(
          eventId: unsignedEvent.id,
          status: EventDeliveryStatus.pending,
          signingState: EventSigningState.pending,
          createdAt: unsignedEvent.createdAt,
          updatedAt: unsignedEvent.createdAt,
          requiresInteractiveSigning: true,
        ),
      );
      await cacheManager.saveRelayDeliveryTarget(
        const RelayDeliveryTarget(
          eventId: 'event-remote-sign',
          relayUrl: 'wss://relay.example',
          reason: RelayDeliveryReason.explicit,
        ),
      );

      await pendingDelivery.flushForRelay('wss://relay.example');

      final savedEvent = await cacheManager.loadEvent(unsignedEvent.id);
      final savedRecord = await cacheManager.loadEventDeliveryRecord(
        unsignedEvent.id,
      );

      expect(savedEvent?.sig, 'remote-sig');
      expect(savedRecord?.signingState, EventSigningState.signed);
      expect(broadcast.broadcastedEvents.map((e) => e.id), [unsignedEvent.id]);
      expect(broadcast.broadcastedEvents.single.sig, 'remote-sig');
    });

    test('replays pending delivery from serialized record when event row is missing', () async {
      final serializedRecord = EventDeliveryRecord(
        eventId: event.id,
        status: EventDeliveryStatus.pending,
        createdAt: event.createdAt,
        updatedAt: event.createdAt,
        serializedEventJson: Nip01EventModel.fromEntity(event).toJsonString(),
      );
      await cacheManager.saveEventDeliveryRecord(serializedRecord);
      await cacheManager.saveRelayDeliveryTarget(
        const RelayDeliveryTarget(
          eventId: 'event-1',
          relayUrl: 'wss://relay.example',
          reason: RelayDeliveryReason.explicit,
        ),
      );
      cacheManager.events.remove(event.id);

      await pendingDelivery.flushForRelay('wss://relay.example');

      expect(broadcast.broadcastedEvents.map((e) => e.id), [event.id]);
      final restoredEvent = await cacheManager.loadEvent(event.id);
      expect(restoredEvent?.content, event.content);
    });

    test(
      'rejected remote signing becomes needsAction and does not broadcast',
      () async {
        final unsignedEvent = Nip01Event(
          id: 'event-remote-rejected',
          pubKey: 'remote-pubkey-rejected',
          createdAt: 1700000200,
          kind: Nip01Event.kTextNodeKind,
          tags: const [],
          content: 'needs approval',
        );
        final signer = _RemoteTestSigner(
          pubKey: unsignedEvent.pubKey,
          onSign: (_) => Future.error(
            SignerRequestRejectedException(
              requestId: 'req-1',
              originalMessage: 'user rejected',
            ),
          ),
        );
        accounts.loginExternalSigner(signer: signer);

        await cacheManager.saveEvent(unsignedEvent);
        await cacheManager.saveEventDeliveryRecord(
          EventDeliveryRecord(
            eventId: unsignedEvent.id,
            status: EventDeliveryStatus.pending,
            signingState: EventSigningState.pending,
            createdAt: unsignedEvent.createdAt,
            updatedAt: unsignedEvent.createdAt,
            requiresInteractiveSigning: true,
          ),
        );
        await cacheManager.saveRelayDeliveryTarget(
          const RelayDeliveryTarget(
            eventId: 'event-remote-rejected',
            relayUrl: 'wss://relay.example',
            reason: RelayDeliveryReason.explicit,
          ),
        );

        await pendingDelivery.flushForRelay('wss://relay.example');

        final savedEvent = await cacheManager.loadEvent(unsignedEvent.id);
        final savedRecord = await cacheManager.loadEventDeliveryRecord(
          unsignedEvent.id,
        );

        expect(savedEvent?.sig, isNull);
        expect(savedRecord?.signingState, EventSigningState.needsAction);
        expect(savedRecord?.status, EventDeliveryStatus.needsAction);
        expect(broadcast.broadcastedEvents, isEmpty);
      },
    );

    test('timed out signing attempt does not block a later retry forever if the original future never completes', () async {
      await pendingDelivery.stop();
      pendingDelivery = PendingBroadcastDelivery(
        eventStore: cacheManager,
        eventDeliveryStore: cacheManager,
        broadcastSender: broadcast,
        accounts: accounts,
        signAttemptTimeout: const Duration(milliseconds: 20),
      );

      final hangingCompleter = Completer<Nip01Event>();
      var signAttempts = 0;
      final unsignedEvent = Nip01Event(
        id: 'event-remote-timeout-stall',
        pubKey: 'remote-timeout-stall-pubkey',
        createdAt: 1700000250,
        kind: Nip01Event.kTextNodeKind,
        tags: const [],
        content: 'first sign hangs forever',
      );
      final signer = _RemoteTestSigner(
        pubKey: unsignedEvent.pubKey,
        onSign: (event) {
          signAttempts += 1;
          if (signAttempts == 1) {
            return hangingCompleter.future;
          }
          return Future.value(event.copyWith(sig: 'signed-after-retry'));
        },
      );
      accounts.loginExternalSigner(signer: signer);

      await cacheManager.saveEvent(unsignedEvent);
      await cacheManager.saveEventDeliveryRecord(
        EventDeliveryRecord(
          eventId: unsignedEvent.id,
          status: EventDeliveryStatus.pending,
          signingState: EventSigningState.pending,
          createdAt: unsignedEvent.createdAt,
          updatedAt: unsignedEvent.createdAt,
          requiresInteractiveSigning: true,
        ),
      );
      await cacheManager.saveRelayDeliveryTarget(
        const RelayDeliveryTarget(
          eventId: 'event-remote-timeout-stall',
          relayUrl: 'wss://relay.example',
          reason: RelayDeliveryReason.explicit,
        ),
      );

      await pendingDelivery.flushForRelay('wss://relay.example');

      final afterTimeoutRecord = await cacheManager.loadEventDeliveryRecord(
        unsignedEvent.id,
      );
      expect(
        afterTimeoutRecord?.signingState,
        EventSigningState.transientFailure,
      );
      expect(signer.signCallCount, 1);
      expect(broadcast.broadcastedEvents, isEmpty);

      await pendingDelivery.flushForRelay('wss://relay.example');

      final savedEvent = await cacheManager.loadEvent(unsignedEvent.id);
      final savedRecord = await cacheManager.loadEventDeliveryRecord(
        unsignedEvent.id,
      );

      expect(signer.signCallCount, 2);
      expect(savedEvent?.sig, 'signed-after-retry');
      expect(savedRecord?.signingState, EventSigningState.signed);
      expect(broadcast.broadcastedEvents.map((e) => e.id), [unsignedEvent.id]);
    });

    test(
      'skips network signer attempt while signer transport relays are offline',
      () async {
        pendingDelivery.startPeriodicRetry(
          connectedRelayUrls: () => const <String>{
            'wss://target-relay.example',
          },
          reconnectRelay: (_) async => false,
          retryInterval: const Duration(hours: 1),
        );

        final unsignedEvent = Nip01Event(
          id: 'event-bunker-offline',
          pubKey: 'bunker-offline-pubkey',
          createdAt: 1700000300,
          kind: Nip01Event.kTextNodeKind,
          tags: const [],
          content: 'offline bunker',
        );
        final signer = _RemoteTestSigner(
          pubKey: unsignedEvent.pubKey,
          requiresSignerNetwork: true,
          transportRelayUrls: const ['wss://bunker-relay.example'],
          onSign: (event) async => event.copyWith(sig: 'should-not-happen'),
        );
        accounts.loginExternalSigner(signer: signer);

        await cacheManager.saveEvent(unsignedEvent);
        await cacheManager.saveEventDeliveryRecord(
          EventDeliveryRecord(
            eventId: unsignedEvent.id,
            status: EventDeliveryStatus.pending,
            signingState: EventSigningState.pending,
            createdAt: unsignedEvent.createdAt,
            updatedAt: unsignedEvent.createdAt,
            requiresInteractiveSigning: true,
          ),
        );
        await cacheManager.saveRelayDeliveryTarget(
          const RelayDeliveryTarget(
            eventId: 'event-bunker-offline',
            relayUrl: 'wss://target-relay.example',
            reason: RelayDeliveryReason.explicit,
          ),
        );

        await pendingDelivery.flushForRelay('wss://target-relay.example');

        final savedEvent = await cacheManager.loadEvent(unsignedEvent.id);
        final savedRecord = await cacheManager.loadEventDeliveryRecord(
          unsignedEvent.id,
        );

        expect(signer.signCallCount, 0);
        expect(savedEvent?.sig, isNull);
        expect(savedRecord?.signingState, EventSigningState.pending);
        expect(broadcast.broadcastedEvents, isEmpty);
      },
    );

    test('transport relay opening retries network signing and immediately flushes connected targets', () async {
      pendingDelivery.startPeriodicRetry(
        connectedRelayUrls: () => const <String>{
          'wss://bunker-relay.example',
          'wss://target-relay.example',
        },
        reconnectRelay: (_) async => false,
        retryInterval: const Duration(hours: 1),
      );

      final unsignedEvent = Nip01Event(
        id: 'event-bunker-online',
        pubKey: 'bunker-online-pubkey',
        createdAt: 1700000400,
        kind: Nip01Event.kTextNodeKind,
        tags: const [],
        content: 'online bunker',
      );
      final signer = _RemoteTestSigner(
        pubKey: unsignedEvent.pubKey,
        requiresSignerNetwork: true,
        transportRelayUrls: const ['wss://bunker-relay.example'],
        onSign: (event) async => event.copyWith(sig: 'bunker-sig'),
      );
      accounts.loginExternalSigner(signer: signer);

      await cacheManager.saveEvent(unsignedEvent);
      await cacheManager.saveEventDeliveryRecord(
        EventDeliveryRecord(
          eventId: unsignedEvent.id,
          status: EventDeliveryStatus.pending,
          signingState: EventSigningState.pending,
          createdAt: unsignedEvent.createdAt,
          updatedAt: unsignedEvent.createdAt,
          requiresInteractiveSigning: true,
        ),
      );
      await cacheManager.saveRelayDeliveryTarget(
        const RelayDeliveryTarget(
          eventId: 'event-bunker-online',
          relayUrl: 'wss://target-relay.example',
          reason: RelayDeliveryReason.explicit,
        ),
      );

      await pendingDelivery.retryInteractiveSigningForTransportRelay(
        'wss://bunker-relay.example',
      );

      final savedEvent = await cacheManager.loadEvent(unsignedEvent.id);
      final savedRecord = await cacheManager.loadEventDeliveryRecord(
        unsignedEvent.id,
      );

      expect(signer.signCallCount, 1);
      expect(savedEvent?.sig, 'bunker-sig');
      expect(savedRecord?.signingState, EventSigningState.signed);
      expect(broadcast.broadcastedEvents.map((e) => e.id), [unsignedEvent.id]);
      expect(broadcast.broadcastedEvents.single.sig, 'bunker-sig');
    });

    test(
      'non-matching transport relay opening does not retry network signer',
      () async {
        pendingDelivery.startPeriodicRetry(
          connectedRelayUrls: () => const <String>{
            'wss://other-relay.example',
            'wss://target-relay.example',
          },
          reconnectRelay: (_) async => false,
          retryInterval: const Duration(hours: 1),
        );

        final unsignedEvent = Nip01Event(
          id: 'event-bunker-other-relay',
          pubKey: 'bunker-other-relay-pubkey',
          createdAt: 1700000500,
          kind: Nip01Event.kTextNodeKind,
          tags: const [],
          content: 'wrong relay',
        );
        final signer = _RemoteTestSigner(
          pubKey: unsignedEvent.pubKey,
          requiresSignerNetwork: true,
          transportRelayUrls: const ['wss://bunker-relay.example'],
          onSign: (event) async => event.copyWith(sig: 'should-not-sign'),
        );
        accounts.loginExternalSigner(signer: signer);

        await cacheManager.saveEvent(unsignedEvent);
        await cacheManager.saveEventDeliveryRecord(
          EventDeliveryRecord(
            eventId: unsignedEvent.id,
            status: EventDeliveryStatus.pending,
            signingState: EventSigningState.pending,
            createdAt: unsignedEvent.createdAt,
            updatedAt: unsignedEvent.createdAt,
            requiresInteractiveSigning: true,
          ),
        );
        await cacheManager.saveRelayDeliveryTarget(
          const RelayDeliveryTarget(
            eventId: 'event-bunker-other-relay',
            relayUrl: 'wss://target-relay.example',
            reason: RelayDeliveryReason.explicit,
          ),
        );

        await pendingDelivery.retryInteractiveSigningForTransportRelay(
          'wss://other-relay.example',
        );

        final savedEvent = await cacheManager.loadEvent(unsignedEvent.id);
        expect(signer.signCallCount, 0);
        expect(savedEvent?.sig, isNull);
        expect(broadcast.broadcastedEvents, isEmpty);
      },
    );

    test(
      'network signer transient failure uses slower retry backoff',
      () async {
        pendingDelivery.startPeriodicRetry(
          connectedRelayUrls: () => const <String>{
            'wss://bunker-relay.example',
          },
          reconnectRelay: (_) async => false,
          retryInterval: const Duration(hours: 1),
        );

        final unsignedEvent = Nip01Event(
          id: 'event-bunker-backoff',
          pubKey: 'bunker-backoff-pubkey',
          createdAt: 1700000600,
          kind: Nip01Event.kTextNodeKind,
          tags: const [],
          content: 'backoff bunker',
        );
        final signer = _RemoteTestSigner(
          pubKey: unsignedEvent.pubKey,
          requiresSignerNetwork: true,
          transportRelayUrls: const ['wss://bunker-relay.example'],
          onSign: (_) => Future.error(Exception('temporary outage')),
        );
        accounts.loginExternalSigner(signer: signer);

        await cacheManager.saveEvent(unsignedEvent);
        await cacheManager.saveEventDeliveryRecord(
          EventDeliveryRecord(
            eventId: unsignedEvent.id,
            status: EventDeliveryStatus.pending,
            signingState: EventSigningState.pending,
            createdAt: unsignedEvent.createdAt,
            updatedAt: unsignedEvent.createdAt,
            requiresInteractiveSigning: true,
          ),
        );
        await cacheManager.saveRelayDeliveryTarget(
          const RelayDeliveryTarget(
            eventId: 'event-bunker-backoff',
            relayUrl: 'wss://target-relay.example',
            reason: RelayDeliveryReason.explicit,
          ),
        );

        await pendingDelivery.retryInteractiveSigningForTransportRelay(
          'wss://bunker-relay.example',
        );

        final savedRecord = await cacheManager.loadEventDeliveryRecord(
          unsignedEvent.id,
        );

        expect(savedRecord?.signingState, EventSigningState.transientFailure);
        expect(savedRecord, isNotNull);
        expect(savedRecord!.nextSignRetryAt, isNotNull);
        expect(savedRecord.nextSignRetryAt! - savedRecord.updatedAt, 15);
      },
    );

    test('non-network interactive signer transient failure uses faster retry backoff', () async {
      final unsignedEvent = Nip01Event(
        id: 'event-local-backoff',
        pubKey: 'local-backoff-pubkey',
        createdAt: 1700000700,
        kind: Nip01Event.kTextNodeKind,
        tags: const [],
        content: 'backoff local',
      );
      final signer = _RemoteTestSigner(
        pubKey: unsignedEvent.pubKey,
        requiresSignerNetwork: false,
        onSign: (_) => Future.error(Exception('temporary local failure')),
      );
      accounts.loginExternalSigner(signer: signer);

      await cacheManager.saveEvent(unsignedEvent);
      await cacheManager.saveEventDeliveryRecord(
        EventDeliveryRecord(
          eventId: unsignedEvent.id,
          status: EventDeliveryStatus.pending,
          signingState: EventSigningState.pending,
          createdAt: unsignedEvent.createdAt,
          updatedAt: unsignedEvent.createdAt,
          requiresInteractiveSigning: true,
        ),
      );
      await cacheManager.saveRelayDeliveryTarget(
        const RelayDeliveryTarget(
          eventId: 'event-local-backoff',
          relayUrl: 'wss://target-relay.example',
          reason: RelayDeliveryReason.explicit,
        ),
      );

      await pendingDelivery.flushForRelay('wss://target-relay.example');

      final savedRecord = await cacheManager.loadEventDeliveryRecord(
        unsignedEvent.id,
      );

      expect(savedRecord?.signingState, EventSigningState.transientFailure);
      expect(savedRecord, isNotNull);
      expect(savedRecord!.nextSignRetryAt, isNotNull);
      expect(savedRecord.nextSignRetryAt! - savedRecord.updatedAt, 5);
    });
  });
}

/// Holds the first delivery record read while [pause] is set, so a test can
/// change the cache in the middle of a flush.
class _PausingCacheManager extends MemCacheManager {
  Completer<void>? pause;
  final paused = Completer<void>();

  @override
  Future<EventDeliveryRecord?> loadEventDeliveryRecord(String eventId) async {
    if (pause case final gate?) {
      pause = null;
      paused.complete();
      await gate.future;
    }
    return super.loadEventDeliveryRecord(eventId);
  }
}

class RecordingBroadcastSender extends BroadcastSender {
  final List<Nip01Event> broadcastedEvents = [];
  final List<AuthPolicy?> broadcastedAuth = [];
  final Set<String> inFlightEventIds = {};
  final Set<String> throwingEventIds = {};
  List<RelayBroadcastResponse> responses = const [];

  @override
  bool isEventInFlight(String eventId) => inFlightEventIds.contains(eventId);

  RecordingBroadcastSender({required MemCacheManager cacheManager})
    : super(
        globalState: GlobalState(),
        eventStore: cacheManager,
        networkEngine: _ThrowingNetworkEngine(),
        accounts: Accounts(_DummySignerFactory()),
        considerDonePercent: 1,
        timeout: const Duration(seconds: 1),
        saveToCache: true,
      );

  @override
  NdkBroadcastResponse broadcast({
    required Nip01Event nostrEvent,
    Iterable<String>? specificRelays,
    EventSigner? customSigner,
    double? considerDonePercent,
    Duration? timeout,
    bool? saveToCache,
    AuthPolicy? auth,
    Iterable<Nip01Event> relatedEvents = const [],
  }) {
    broadcastedEvents.add(nostrEvent);
    broadcastedAuth.add(auth);
    if (throwingEventIds.contains(nostrEvent.id)) {
      throw StateError('broadcast of ${nostrEvent.id} failed');
    }
    return NdkBroadcastResponse(
      publishEvent: nostrEvent,
      broadcastDoneStream: Stream.value(responses),
    );
  }
}

class _ThrowingNetworkEngine implements NetworkEngine {
  @override
  void handleRequest(requestState) {
    throw UnimplementedError();
  }

  @override
  NdkBroadcastResponse handleEventBroadcast({
    required Nip01Event nostrEvent,
    required EventSigner? signer,
    required BroadcastState broadcastState,
    Iterable<String>? specificRelays,
  }) {
    throw UnimplementedError();
  }
}

class _DummySignerFactory implements LocalEventSignerFactory {
  @override
  EventSigner create({String? privateKey, String? publicKey}) {
    return _DummySigner(publicKey ?? 'dummy');
  }

  @override
  EventSigner createWithNewKeyPair() => _DummySigner('dummy-public');

  @override
  String derivePublicKey(String privateKey) => 'dummy';

  @override
  (String privateKey, String publicKey) generateKeyPair() =>
      ('dummy-private', 'dummy-public');
}

class _DummySigner implements EventSigner {
  final String pubKey;

  _DummySigner(this.pubKey);

  @override
  bool get requiresInteractiveSigning => false;

  @override
  bool get requiresSignerNetwork => false;

  @override
  Iterable<String> get signerTransportRelayUrls => const <String>[];

  @override
  bool canSign() => false;

  @override
  bool cancelRequest(String requestId) => false;

  @override
  Future<String?> decrypt(String msg, String destPubKey, {String? id}) async =>
      null;

  @override
  Future<String?> decryptNip44({
    required String ciphertext,
    required String senderPubKey,
  }) async => null;

  @override
  Future<void> dispose() async {}

  @override
  Future<String?> encrypt(String msg, String destPubKey, {String? id}) async =>
      null;

  @override
  Future<String?> encryptNip44({
    required String plaintext,
    required String recipientPubKey,
  }) async => null;

  @override
  String getPublicKey() => pubKey;

  @override
  List<PendingSignerRequest> get pendingRequests => const [];

  @override
  Stream<List<PendingSignerRequest>> get pendingRequestsStream =>
      const Stream.empty();

  @override
  Future<Nip01Event> sign(Nip01Event event) async => event;
}

class _RemoteTestSigner implements EventSigner {
  final String pubKey;
  final Future<Nip01Event> Function(Nip01Event event) onSign;
  final List<PendingSignerRequest> _pendingRequests;
  final bool _requiresSignerNetwork;
  final List<String> _transportRelayUrls;
  int signCallCount = 0;

  _RemoteTestSigner({
    required this.pubKey,
    required this.onSign,
    this._requiresSignerNetwork = false,
    List<String>? transportRelayUrls,
    List<PendingSignerRequest>? pendingRequests,
  }) : _pendingRequests = pendingRequests ?? [],
       _transportRelayUrls = transportRelayUrls ?? const [];

  @override
  bool get requiresInteractiveSigning => true;

  @override
  bool get requiresSignerNetwork => _requiresSignerNetwork;

  @override
  Iterable<String> get signerTransportRelayUrls =>
      List<String>.unmodifiable(_transportRelayUrls);

  @override
  bool canSign() => true;

  @override
  bool cancelRequest(String requestId) => false;

  @override
  Future<String?> decrypt(String msg, String destPubKey, {String? id}) async =>
      null;

  @override
  Future<String?> decryptNip44({
    required String ciphertext,
    required String senderPubKey,
  }) async => null;

  @override
  Future<void> dispose() async {}

  @override
  Future<String?> encrypt(String msg, String destPubKey, {String? id}) async =>
      null;

  @override
  Future<String?> encryptNip44({
    required String plaintext,
    required String recipientPubKey,
  }) async => null;

  @override
  String getPublicKey() => pubKey;

  @override
  List<PendingSignerRequest> get pendingRequests =>
      List<PendingSignerRequest>.unmodifiable(_pendingRequests);

  @override
  Stream<List<PendingSignerRequest>> get pendingRequestsStream =>
      Stream.value(pendingRequests);

  @override
  Future<Nip01Event> sign(Nip01Event event) {
    signCallCount += 1;
    return onSign(event);
  }
}
