import 'dart:async';
import 'dart:convert';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

class _Transport implements NostrTransport {
  final incoming = StreamController<dynamic>.broadcast();
  final List<String> sent = [];
  bool open = true;
  Object? sendError;

  @override
  Future<void> ready = Future.value();

  @override
  bool isOpen() => open;

  @override
  bool isConnecting() => false;

  @override
  Future<void> close() async {
    open = false;
    await incoming.close();
  }

  @override
  void send(dynamic data) {
    final error = sendError;
    if (error != null) throw error;
    sent.add(data as String);
  }

  @override
  StreamSubscription listen(
    void Function(dynamic) onData, {
    Function? onError,
    void Function()? onDone,
  }) => incoming.stream.listen(onData, onError: onError, onDone: onDone);

  @override
  int? closeCode() => null;

  @override
  String? closeReason() => null;

  void emit(List<Object?> frame) => incoming.add(jsonEncode(frame));

  List<List<dynamic>> framesOfType(String type) => [
    for (final raw in sent)
      if (jsonDecode(raw) case final List<dynamic> frame when frame[0] == type)
        frame,
  ];
}

class _Factory implements NostrTransportFactory {
  final List<_Transport> transports = [];
  bool nextOpen = true;
  Function? onReconnect;
  Function(int?, Object?, String?)? onDisconnect;

  @override
  NostrTransport call(
    String url, {
    Function? onReconnect,
    Function(int?, Object?, String?)? onDisconnect,
  }) {
    this.onReconnect = onReconnect;
    this.onDisconnect = onDisconnect;
    final transport = _Transport()..open = nextOpen;
    transports.add(transport);
    return transport;
  }
}

const _url = 'wss://publish.test';
const _timeout = Duration(seconds: 2);

void main() {
  late _Factory factory;
  late PipelineRelayPool pool;
  final key = RelayConnectionKey.anonymous(_url);

  Future<void> flush() =>
      Future<void>.delayed(const Duration(milliseconds: 10));

  Nip01Event signedNote(String content) => Nip01Event(
    pubKey: 'a' * 64,
    kind: 1,
    tags: const [],
    content: content,
    sig: 'b' * 128,
  );

  Future<(Future<RelayPublishOutcome>, _Transport)> startPublish(
    Nip01Event event, {
    Duration timeout = _timeout,
  }) async {
    await pool.connect(key);
    final outcome = pool.publish(key, event, timeout: timeout);
    await flush();
    return (outcome, factory.transports.last);
  }

  setUp(() {
    factory = _Factory();
    pool = PipelineRelayPool(
      transportFactory: factory,
      blockedRelays: {'wss://blocked.test'},
      connectTimeout: const Duration(milliseconds: 100),
      reconnectGiveUpTimeout: const Duration(milliseconds: 30),
    );
  });

  tearDown(() => pool.closeAll());

  group('answered by the relay', () {
    test('sends the EVENT frame and reports acceptance', () async {
      final event = signedNote('hello');
      final (outcome, transport) = await startPublish(event);

      final frame = transport.framesOfType('EVENT').single;
      expect(frame[1]['id'], event.id);
      expect(frame[1]['sig'], event.sig);

      transport.emit(['OK', event.id, true, 'duplicate: already have it']);
      expect(
        await outcome,
        const RelayPublishOutcome(
          RelayPublishStatus.accepted,
          message: 'duplicate: already have it',
        ),
      );
    });

    test('reports a rejection with the relay message', () async {
      final event = signedNote('no');
      final (outcome, transport) = await startPublish(event);
      transport.emit(['OK', event.id, false, 'blocked: not here']);

      expect(
        await outcome,
        const RelayPublishOutcome(
          RelayPublishStatus.rejected,
          message: 'blocked: not here',
        ),
      );
    });

    test('an OK for another event does not answer', () async {
      final first = signedNote('first');
      final second = signedNote('second');
      final (firstOutcome, transport) = await startPublish(first);
      final (secondOutcome, _) = await startPublish(second);

      transport.emit(['OK', second.id, false, 'blocked: second']);
      transport.emit(['OK', first.id, true, '']);

      expect((await firstOutcome).status, RelayPublishStatus.accepted);
      expect((await secondOutcome).status, RelayPublishStatus.rejected);
    });
  });

  group('the same event twice', () {
    test('concurrent calls share one frame and its outcome', () async {
      final event = signedNote('shared');
      final (first, transport) = await startPublish(event);
      final (second, _) = await startPublish(event);

      expect(transport.framesOfType('EVENT'), hasLength(1));
      transport.emit(['OK', event.id, true, 'stored']);

      expect(await first, await second);
      expect((await first).message, 'stored');
    });

    test('a call after the answer sends again', () async {
      final event = signedNote('again');
      final (first, transport) = await startPublish(event);
      transport.emit(['OK', event.id, false, 'auth-required: log in']);
      expect((await first).status, RelayPublishStatus.rejected);

      final (second, _) = await startPublish(event);
      expect(transport.framesOfType('EVENT'), hasLength(2));
      transport.emit(['OK', event.id, true, '']);
      expect((await second).status, RelayPublishStatus.accepted);
    });

    test('each call keeps its own timeout', () async {
      final event = signedNote('patience');
      final (short, transport) = await startPublish(
        event,
        timeout: const Duration(milliseconds: 40),
      );
      final (long, _) = await startPublish(event);

      expect((await short).status, RelayPublishStatus.timedOut);
      transport.emit(['OK', event.id, true, '']);
      expect((await long).status, RelayPublishStatus.accepted);
      expect(transport.framesOfType('EVENT'), hasLength(1));
    });

    test('anonymous and authenticated sends are answered apart', () async {
      final event = signedNote('two identities');
      final bound = RelayConnectionKey.authenticated(_url, 'c' * 64);
      final (anonymous, anonymousTransport) = await startPublish(event);
      final authenticated = pool.publish(bound, event, timeout: _timeout);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      final boundTransport = factory.transports.last;

      expect(boundTransport, isNot(same(anonymousTransport)));
      expect(anonymousTransport.framesOfType('EVENT'), hasLength(1));
      expect(boundTransport.framesOfType('EVENT'), hasLength(1));

      boundTransport.emit(['OK', event.id, true, '']);
      anonymousTransport.emit(['OK', event.id, false, 'auth-required: no']);
      expect((await authenticated).status, RelayPublishStatus.accepted);
      expect((await anonymous).status, RelayPublishStatus.rejected);
    });
  });

  group('unanswered', () {
    test('times out and ignores the late OK', () async {
      final event = signedNote('late');
      final (outcome, transport) = await startPublish(
        event,
        timeout: const Duration(milliseconds: 20),
      );
      expect((await outcome).status, RelayPublishStatus.timedOut);

      transport.emit(['OK', event.id, true, '']);
      await flush();

      final (retry, _) = await startPublish(event);
      expect(transport.framesOfType('EVENT'), hasLength(2));
      transport.emit(['OK', event.id, false, 'blocked: retry']);
      expect((await retry).status, RelayPublishStatus.rejected);
    });

    test('a disconnect ends it without waiting for the timeout', () async {
      final event = signedNote('dropped');
      final (outcome, transport) = await startPublish(event);

      transport.open = false;
      factory.onDisconnect?.call(null, null, 'gone');

      expect((await outcome).status, RelayPublishStatus.disconnected);
    });

    test('a reconnect does not replay it', () async {
      final event = signedNote('reconnect');
      final (outcome, transport) = await startPublish(event);

      factory.onReconnect?.call();
      expect((await outcome).status, RelayPublishStatus.disconnected);
      await flush();
      expect(transport.framesOfType('EVENT'), hasLength(1));

      final (retry, _) = await startPublish(event);
      expect(transport.framesOfType('EVENT'), hasLength(2));
      transport.emit(['OK', event.id, true, '']);
      expect((await retry).status, RelayPublishStatus.accepted);
    });

    test('closing the pool ends it', () async {
      final (outcome, _) = await startPublish(signedNote('closing'));
      await pool.closeAll();
      expect((await outcome).status, RelayPublishStatus.disconnected);
    });
  });

  group('not sent', () {
    test('an unsigned event opens no connection', () async {
      final unsigned = Nip01Event(
        pubKey: 'a' * 64,
        kind: 1,
        tags: const [],
        content: 'unsigned',
      );
      final outcome = await pool.publish(key, unsigned, timeout: _timeout);
      expect(outcome.status, RelayPublishStatus.notSent);
      expect(factory.transports, isEmpty);
    });

    test('a blocked relay opens no connection', () async {
      final outcome = await pool.publish(
        RelayConnectionKey.anonymous('wss://blocked.test'),
        signedNote('blocked'),
        timeout: _timeout,
      );
      expect(outcome.status, RelayPublishStatus.notSent);
      expect(factory.transports, isEmpty);
    });

    test('an unreachable relay is reported', () async {
      factory.nextOpen = false;
      final outcome = await pool.publish(
        key,
        signedNote('unreachable'),
        timeout: _timeout,
      );
      expect(outcome.status, RelayPublishStatus.notSent);
    });

    test('a failing socket is reported and leaves nothing behind', () async {
      final event = signedNote('broken socket');
      await pool.connect(key);
      final transport = factory.transports.single
        ..sendError = StateError('broken');
      final outcome = await pool.publish(key, event, timeout: _timeout);
      expect(outcome.status, RelayPublishStatus.notSent);

      transport.sendError = null;
      final (retry, _) = await startPublish(event);
      expect(transport.framesOfType('EVENT'), hasLength(1));
      transport.emit(['OK', event.id, true, '']);
      expect((await retry).status, RelayPublishStatus.accepted);
    });
  });

  group('hostile frames', () {
    test('malformed OKs neither answer nor throw', () async {
      final event = signedNote('malformed');
      final (outcome, transport) = await startPublish(event);

      transport
        ..emit(['OK'])
        ..emit(['OK', event.id])
        ..emit(['OK', null, true, ''])
        ..emit(['OK', 7, true, ''])
        ..emit(['OK', event.id, null])
        ..emit(['OK', event.id, 'true', ''])
        ..emit(['OK', 'unknown', true, '']);
      await flush();
      transport.emit([
        'OK',
        event.id,
        true,
        {'not': 'text'},
      ]);

      expect(
        await outcome,
        const RelayPublishOutcome(RelayPublishStatus.accepted),
      );
    });

    test('caps an oversized message', () async {
      final event = signedNote('oversized');
      final (outcome, transport) = await startPublish(event);
      transport.emit(['OK', event.id, false, 'x' * 100000]);
      expect((await outcome).message, hasLength(1024));
    });
  });
}
