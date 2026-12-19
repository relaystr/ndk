import 'dart:async';
import 'dart:convert';

import 'package:ndk/domain_layer/usecases/nwc/nwc_notification.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/domain_layer/entities/broadcast_state.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/nips/nip04/nip04.dart';
import 'package:ndk_core/shared/nips/nip44/nip44.dart';
import 'package:test/test.dart';

const _walletSecret =
    '0000000000000000000000000000000000000000000000000000000000000001';
const _clientSecret =
    '0000000000000000000000000000000000000000000000000000000000000002';
final _walletPubkey = Bip340.getPublicKey(_walletSecret);
final _uri =
    'nostr+walletconnect://$_walletPubkey?relay=wss://wallet.example&secret=$_clientSecret';

class _Requests implements Requests {
  final active = <String, (List<Filter>, StreamController<Nip01Event>)>{};
  int opened = 0;
  bool failSubscription = false;
  bool failClose = false;
  Completer<void>? queryGate;
  List<List<String>> infoTags = [];

  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName == #query) {
      return NdkResponse(
        'info',
        (() async* {
          await queryGate?.future;
          yield Nip01Event(
            pubKey: _walletPubkey,
            kind: 13194,
            tags: infoTags,
            content: 'get_info get_balance pay_invoice lookup_invoice',
          );
        })(),
      );
    }
    if (call.memberName == #subscription) {
      if (failSubscription) throw StateError('subscription failed');
      final filters = call.namedArguments[#filters] as List<Filter>;
      final id = 'nwc-${opened++}';
      final controller = StreamController<Nip01Event>();
      active[id] = (filters, controller);
      return NdkResponse(id, controller.stream);
    }
    return super.noSuchMethod(call);
  }

  @override
  Future<void> closeSubscription(String id, {String debugLabel = ''}) async {
    await active.remove(id)?.$2.close();
    if (failClose) throw StateError('cleanup failed');
  }

  void deliver(Nip01Event event) {
    for (final entry in active.values.toList()) {
      // Deliberately do not enforce `since`: listener must reject history too.
      if (entry.$1.any(
        (f) =>
            f.kinds!.contains(event.kind) &&
            (f.eTags == null || f.eTags!.contains(event.getEId())),
      )) {
        entry.$2.add(event);
      }
    }
  }
}

class _Broadcast implements Broadcast {
  final _Requests requests;
  final sent = <Nip01Event>[];
  bool fail = false;
  bool autoReply = true;
  Map<String, dynamic> lookupResult = {};
  Completer<void>? ackGate;
  _Broadcast(this.requests);

  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName == #broadcast) {
      final event = call.namedArguments[#nostrEvent] as Nip01Event;
      expect(call.namedArguments[#retryDelivery], isFalse);
      expect(call.namedArguments[#saveToCache], isFalse);
      expect(
        requests.active.values.any(
          (entry) => entry.$1.any((f) => f.kinds!.contains(23195)),
        ),
        isTrue,
        reason: 'response subscription must exist before publication',
      );
      sent.add(event);
      if (fail) throw StateError('broadcast failed');
      if (autoReply) reply(event);
      return NdkBroadcastResponse(
        publishEvent: event,
        broadcastDoneStream: const Stream.empty(),
        broadcastDoneFuture: (() async {
          await ackGate?.future;
          return <RelayBroadcastResponse>[];
        })(),
      );
    }
    return super.noSuchMethod(call);
  }

  void reply(Nip01Event event) {
    final request = jsonDecode(
      Nip04.decrypt(
        _walletSecret,
        Bip340.getPublicKey(_clientSecret),
        event.content,
      ),
    ) as Map;
    final method = request['method'];
    final result = switch (method) {
      'get_balance' => {'balance': 12000},
      'pay_invoice' => {'preimage': 'preimage'},
      'lookup_invoice' => lookupResult,
      _ => {
        'methods': ['get_info', 'get_balance', 'pay_invoice'],
        'notifications': [],
        'alias': 'Test',
        'color': '',
        'pubkey': _walletPubkey,
        'network': 'regtest',
        'block_height': 0,
        'block_hash': '',
      },
    };
    requests.deliver(
      Nip01Event(
        pubKey: _walletPubkey,
        kind: 23195,
        tags: [
          ['e', event.id],
        ],
        content: Nip04.encrypt(
          _walletSecret,
          Bip340.getPublicKey(_clientSecret),
          jsonEncode({'result_type': method, 'result': result}),
        ),
      ),
    );
  }
}

Future<void> _flush() => pumpEventQueue(times: 30);

void main() {
  late _Requests requests;
  late _Broadcast broadcast;
  late Nwc nwc;
  setUp(() {
    requests = _Requests();
    broadcast = _Broadcast(requests);
    nwc = Nwc(
      requests: requests,
      broadcast: broadcast,
      eventSignerFactory: Bip340EventSignerFactory(),
    );
  });
  tearDown(() async => nwc.disconnectAll());

  test(
    'idle suspension preserves streams and resumes one fresh listener',
    () async {
      final connection = await nwc.connect(_uri);
      var streamClosed = false;
      final listener = connection.notificationStream.stream.listen(
        (_) {},
        onDone: () => streamClosed = true,
      );
      await nwc.setBackgrounded(true);
      expect(requests.active, isEmpty);
      expect(streamClosed, isFalse);
      await nwc.setBackgrounded(false);
      await nwc.setBackgrounded(false);
      expect(requests.active.length, 1);
      final filters = requests.active.values.single.$1;
      expect(filters, hasLength(1));
      expect(filters.single.kinds, containsAll([23195, 23196]));
      expect(filters.single.since, isNotNull);
      await listener.cancel();
    },
  );

  test(
    'background RPC reopens then closes only its own subscription',
    () async {
      final connection = await nwc.connect(_uri);
      await nwc.setBackgrounded(true);
      final unrelated = requests.subscription(
        filters: [
          Filter(kinds: [1]),
        ],
      );
      final unrelatedListener = unrelated.stream.listen((_) {});
      expect((await nwc.getBalance(connection)).balanceSats, 12);
      expect(requests.active.keys, [unrelated.requestId]);
      await unrelatedListener.cancel();
      await requests.closeSubscription(unrelated.requestId);
    },
  );

  test(
    'in-flight payment survives background and closes after response',
    () async {
      final connection = await nwc.connect(_uri);
      broadcast.autoReply = false;
      final payment = nwc.payInvoice(connection, invoice: 'lnbc-test');
      await _flush();
      await nwc.setBackgrounded(true);
      expect(requests.active.length, 1);
      broadcast.reply(broadcast.sent.single);
      expect((await payment).preimage, 'preimage');
      expect(requests.active, isEmpty);
    },
  );

  test(
    'lookup of a failed payment that omits optional fields resolves',
    () async {
      final connection = await nwc.connect(_uri);
      broadcast.lookupResult = {
        'type': 'outgoing',
        'state': 'failed',
        'payment_hash': 'hash',
        'amount': 1000,
        'fees_paid': 0,
        'created_at': 1700000000,
      };
      final response = await nwc.lookupInvoice(
        connection,
        invoice: 'lnbc-test',
      );
      expect(response.state, 'failed');
      expect(response.preimage, isNull);
    },
  );

  test(
    'an unparsable reply fails the request at once, not by timeout',
    () async {
      final connection = await nwc.connect(_uri);
      // payment_hash is required; the reply cannot be parsed without it.
      broadcast.lookupResult = {'type': 'outgoing'};
      await expectLater(
        nwc
            .lookupInvoice(connection, invoice: 'lnbc-test')
            .timeout(const Duration(seconds: 5)),
        throwsA(
          predicate(
            (e) =>
                e.toString().contains('INVALID_RESPONSE') &&
                !e.toString().contains('Timed out'),
          ),
        ),
      );
      expect(connection.isClosed, isFalse);
    },
  );

  test('concurrent requests retain listener until last reply', () async {
    final connection = await nwc.connect(_uri);
    await nwc.setBackgrounded(true);
    broadcast.autoReply = false;
    final first = nwc.getBalance(connection);
    final second = nwc.payInvoice(connection, invoice: 'lnbc-test');
    await _flush();
    broadcast.reply(
      broadcast.sent.firstWhere(
        (event) =>
            (jsonDecode(
              Nip04.decrypt(
                _walletSecret,
                Bip340.getPublicKey(_clientSecret),
                event.content,
              ),
            ) as Map)['method'] ==
            'get_balance',
      ),
    );
    await first;
    expect(requests.active.length, 1);
    broadcast.reply(
      broadcast.sent.firstWhere(
        (event) =>
            (jsonDecode(
              Nip04.decrypt(
                _walletSecret,
                Bip340.getPublicKey(_clientSecret),
                event.content,
              ),
            ) as Map)['method'] ==
            'pay_invoice',
      ),
    );
    await second;
    expect(requests.active, isEmpty);
  });

  test('broadcast failure and timeout release request ownership', () async {
    final connection = await nwc.connect(_uri);
    await nwc.setBackgrounded(true);
    broadcast.fail = true;
    await expectLater(nwc.getBalance(connection), throwsStateError);
    expect(requests.active, isEmpty);
    broadcast.fail = false;
    broadcast.autoReply = false;
    await expectLater(
      nwc.getBalance(connection, timeout: const Duration(milliseconds: 10)),
      throwsA(isA<String>()),
    );
    expect(requests.active, isEmpty);
    broadcast.autoReply = true;
    expect((await nwc.getBalance(connection)).balanceSats, 12);
    expect(requests.active, isEmpty);
  });

  test(
    'subscription failure releases pin and later requests recover',
    () async {
      final connection = await nwc.connect(_uri);
      await nwc.setBackgrounded(true);
      requests.failSubscription = true;
      await expectLater(nwc.getBalance(connection), throwsStateError);
      requests.failSubscription = false;
      expect((await nwc.getBalance(connection)).balanceSats, 12);
      expect(requests.active, isEmpty);
    },
  );

  test(
    'background during connection initialization keeps get_info reliable',
    () async {
      requests.queryGate = Completer<void>();
      final connectionFuture = nwc.connect(
        _uri,
        doGetInfoMethod: true,
        requireGetInfoResponse: true,
      );
      await nwc.setBackgrounded(true);
      requests.queryGate!.complete();
      final connection = await connectionFuture;
      expect(connection.info, isNotNull);
      expect(requests.active, isEmpty);
      await nwc.setBackgrounded(false);
      expect(requests.active.values.single.$1.first.since, isNotNull);
    },
  );

  test(
    'tagged request remains live when notification listener closes',
    () async {
      final connection = await nwc.connect(_uri, useETagForEachRequest: true);
      broadcast.autoReply = false;
      final payment = nwc.payInvoice(connection, invoice: 'lnbc-test');
      await _flush();
      expect(requests.active.length, 2);
      await nwc.setBackgrounded(true);
      expect(requests.active.length, 1);
      broadcast.reply(broadcast.sent.single);
      await payment;
      expect(requests.active, isEmpty);
    },
  );

  test('tagged background RPC closes dedicated listener', () async {
    final connection = await nwc.connect(_uri, useETagForEachRequest: true);
    await nwc.setBackgrounded(true);
    await nwc.getBalance(connection);
    expect(requests.active, isEmpty);
  });

  test(
    'request during disconnect is refused and leaks no subscription',
    () async {
      final connection = await nwc.connect(_uri);
      await nwc.setBackgrounded(true);
      expect(requests.active, isEmpty);
      final disconnecting = nwc.disconnect(connection);
      await expectLater(
        nwc.getBalance(connection, timeout: const Duration(milliseconds: 200)),
        throwsA(isA<StateError>()),
      );
      await disconnecting;
      await _flush();
      expect(requests.active, isEmpty);
      expect(broadcast.sent, isEmpty);
    },
  );

  test('cleanup failure does not replace successful payment', () async {
    final connection = await nwc.connect(_uri, useETagForEachRequest: true);
    await nwc.setBackgrounded(true);
    requests.failClose = true;
    expect(
      (await nwc.payInvoice(connection, invoice: 'lnbc-test')).preimage,
      'preimage',
    );
    requests.failClose = false;
  });

  test('cold request waits until its exact subscription is sent', () async {
    final sent = Completer<void>();
    final checkedIds = <String>[];
    nwc = Nwc(
      requests: requests,
      broadcast: broadcast,
      eventSignerFactory: Bip340EventSignerFactory(),
      waitForRequestSent: (id, timeout) {
        checkedIds.add(id);
        return sent.future.timeout(timeout);
      },
    );
    final connection = await nwc.connect(_uri);
    await nwc.setBackgrounded(true);
    final payment = nwc.payInvoice(connection, invoice: 'lnbc-test');
    await _flush();
    expect(broadcast.sent, isEmpty);
    expect(checkedIds, isNotEmpty);
    expect(checkedIds.toSet(), {requests.active.keys.single});
    sent.complete();
    expect((await payment).preimage, 'preimage');
    expect(requests.active, isEmpty);
  });

  test('subscription readiness timeout releases idle connection', () async {
    nwc = Nwc(
      requests: requests,
      broadcast: broadcast,
      eventSignerFactory: Bip340EventSignerFactory(),
      waitForRequestSent: (_, timeout) =>
          Completer<void>().future.timeout(timeout),
    );
    final connection = await nwc.connect(_uri);
    await nwc.setBackgrounded(true);
    await expectLater(
      nwc.getBalance(connection, timeout: const Duration(milliseconds: 10)),
      throwsA(isA<TimeoutException>()),
    );
    expect(broadcast.sent, isEmpty);
    expect(requests.active, isEmpty);
  });

  test(
    'valid reply releases background connection before delayed ACK',
    () async {
      final connection = await nwc.connect(_uri);
      await nwc.setBackgrounded(true);
      broadcast.ackGate = Completer<void>();
      expect(
        (await nwc.payInvoice(connection, invoice: 'lnbc-test')).preimage,
        'preimage',
      );
      expect(requests.active, isEmpty);
      broadcast.ackGate!.completeError(StateError('late ACK failure'));
      await _flush();
    },
  );

  test('an unreadable notification is dropped and later ones arrive', () async {
    final connection = await nwc.connect(_uri);
    final notifications = <NwcNotification>[];
    final listener = connection.notificationStream.stream.listen(
      notifications.add,
    );
    void deliver(String payload) => requests.deliver(
      Nip01Event(
        pubKey: _walletPubkey,
        kind: 23196,
        tags: [],
        content: Nip04.encrypt(
          _walletSecret,
          Bip340.getPublicKey(_clientSecret),
          payload,
        ),
      ),
    );

    deliver('not json');
    deliver('[]');
    deliver(
      jsonEncode({
        'notification_type': 'payment_received',
        'notification': {'type': 'incoming', 'amount': 'many'},
      }),
    );
    deliver(
      jsonEncode({
        'notification_type': 'payment_received',
        'notification': {'type': 'incoming', 'amount': 1000, 'created_at': 1},
      }),
    );
    await _flush();

    expect(notifications.single.amount, 1000);
    await listener.cancel();
  });

  test('a NIP-44 notification without invoice and hash is delivered', () async {
    requests.infoTags = [
      ['encryption', 'nip44_v2 nip04'],
      ['notifications', 'payment_sent'],
    ];
    final connection = await nwc.connect(_uri);
    final notifications = <NwcNotification>[];
    final listener = connection.notificationStream.stream.listen(
      notifications.add,
    );
    requests.deliver(
      Nip01Event(
        pubKey: _walletPubkey,
        kind: 23197,
        tags: [],
        content: await Nip44.encryptMessage(
          jsonEncode({
            'notification_type': 'payment_sent',
            'notification': {'type': 'outgoing', 'amount': 7, 'created_at': 1},
          }),
          _walletSecret,
          Bip340.getPublicKey(_clientSecret),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await _flush();

    expect(notifications.single.isPaymentSent, isTrue);
    expect(notifications.single.paymentHash, isNull);
    await listener.cancel();
  });

  test('same-second notification replay emits once across resume', () async {
    final connection = await nwc.connect(_uri);
    final notifications = <Object>[];
    final listener = connection.notificationStream.stream.listen(
      notifications.add,
    );
    final event = Nip01Event(
      pubKey: _walletPubkey,
      kind: 23196,
      tags: [],
      content: Nip04.encrypt(
        _walletSecret,
        Bip340.getPublicKey(_clientSecret),
        jsonEncode({
          'notification_type': 'payment_received',
          'notification': {
            'type': 'incoming',
            'invoice': 'lnbc',
            'preimage': 'preimage',
            'payment_hash': 'hash',
            'amount': 1000,
            'fees_paid': 0,
            'created_at': 1,
          },
        }),
      ),
    );
    requests.deliver(event);
    await _flush();
    expect(notifications.length, 1);
    await nwc.setBackgrounded(true);
    await nwc.setBackgrounded(false);
    requests.deliver(event);
    await _flush();
    expect(notifications.length, 1);
    await listener.cancel();
  });

  test('historical notifications do not replay after resume', () async {
    final connection = await nwc.connect(_uri);
    final notifications = <Object>[];
    final listener = connection.notificationStream.stream.listen(
      notifications.add,
    );
    await nwc.setBackgrounded(true);
    await nwc.setBackgrounded(false);
    requests.deliver(
      Nip01Event(
        pubKey: _walletPubkey,
        kind: 23196,
        createdAt: 1,
        tags: [],
        content: 'must not decrypt old history',
      ),
    );
    await _flush();
    expect(notifications, isEmpty);
    await listener.cancel();
  });

  test(
    'historical responses are ignored before decryption after resume',
    () async {
      final connection = await nwc.connect(_uri);
      final responses = <Object>[];
      final listener = connection.responseStream.stream.listen(responses.add);
      await nwc.setBackgrounded(true);
      await nwc.setBackgrounded(false);
      requests.deliver(
        Nip01Event(
          pubKey: _walletPubkey,
          kind: 23195,
          createdAt: 1,
          tags: [
            ['e', 'historical-request'],
          ],
          content: 'must not decrypt old history',
        ),
      );
      await _flush();
      expect(responses, isEmpty);
      await listener.cancel();
    },
  );
  test('non-spec error result_type fails fast with wallet error', () async {
    final connection = await nwc.connect(_uri, ignoreCapabilitiesCheck: true);
    broadcast.autoReply = false;
    final future = nwc.makeHoldInvoice(
      connection,
      amountSats: 29,
      paymentHash: '00' * 32,
      timeout: const Duration(seconds: 5),
    );
    await _flush();
    requests.deliver(
      Nip01Event(
        pubKey: _walletPubkey,
        kind: 23195,
        tags: [
          ['e', broadcast.sent.last.id],
        ],
        content: Nip04.encrypt(
          _walletSecret,
          Bip340.getPublicKey(_clientSecret),
          jsonEncode({
            'result_type': 'error',
            'error': {
              'code': 'OTHER',
              'message': 'amount must be at least 1000000 msat',
            },
            'result': null,
          }),
        ),
      ),
    );
    await expectLater(
      future,
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('amount must be at least 1000000 msat'),
        ),
      ),
    );
  });
}
