import 'dart:async';
import 'dart:convert';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

class _Transport implements NostrTransport {
  final incoming = StreamController<dynamic>.broadcast();
  final List<String> sent = [];
  int listenCount = 0;
  bool open = true;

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
  void send(dynamic data) => sent.add(data as String);

  @override
  StreamSubscription listen(
    void Function(dynamic) onData, {
    Function? onError,
    void Function()? onDone,
  }) {
    listenCount++;
    return incoming.stream.listen(onData, onError: onError, onDone: onDone);
  }

  @override
  int? closeCode() => null;

  @override
  String? closeReason() => null;

  void emit(String raw) => incoming.add(raw);
}

class _Factory implements NostrTransportFactory {
  final List<_Transport> transports = [];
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
    final transport = _Transport();
    transports.add(transport);
    return transport;
  }
}

const _url = 'wss://pool.test';

void main() {
  late _Factory factory;
  late PipelineRelayPool pool;

  Future<void> flush() =>
      Future<void>.delayed(const Duration(milliseconds: 10));

  setUp(() {
    factory = _Factory();
    pool = PipelineRelayPool(
      transportFactory: factory,
      reconnectGiveUpTimeout: const Duration(milliseconds: 30),
    );
  });

  tearDown(() => pool.closeAll());

  Nip01Event note(String content) =>
      Nip01Event(pubKey: 'a' * 64, kind: 1, tags: const [], content: content);

  PipelineRelayRequest binding({
    required String wireId,
    required List<Nip01Event> events,
    required List<String> eoses,
    required List<Object> errors,
    bool closeOnEose = true,
    RelayConnectionKey? key,
  }) => PipelineRelayRequest(
    requestId: 'request',
    planVersion: 'request:initial',
    subrequestIndex: 1,
    subrequestTotal: 1,
    wireId: wireId,
    key: key ?? RelayConnectionKey.anonymous(_url),
    filters: [
      Filter(kinds: const [1]),
    ],
    auth: null,
    closeOnEose: closeOnEose,
    onEvent: (event, url) => events.add(event),
    onEose: eoses.add,
    onClosed: (message, url) => errors.add(message ?? 'closed'),
    onError: (error, url) => errors.add(error ?? StateError('error')),
  );

  test('sends REQ and routes EVENT/EOSE on one shared listener', () async {
    final events = <Nip01Event>[];
    final eoses = <String>[];
    final errors = <Object>[];
    final request = binding(
      wireId: 'pool-1',
      events: events,
      eoses: eoses,
      errors: errors,
    );
    pool.register(request);

    expect(await pool.sendReq(request), isNull);
    final transport = factory.transports.single;
    final sent = jsonDecode(transport.sent.single) as List<dynamic>;
    expect(sent[0], 'REQ');
    expect(sent[1], request.wireId);
    expect(transport.listenCount, 1);

    transport.emit(
      jsonEncode([
        'EVENT',
        request.wireId,
        Nip01EventModel.fromEntity(note('from relay')).toJson(),
      ]),
    );
    transport.emit(jsonEncode(['EOSE', request.wireId]));
    await flush();

    expect(events.single.content, 'from relay');
    expect(events.single.sources, contains(_url));
    expect(eoses, [_url]);
    expect(errors, isEmpty);
    expect(request.endedByRelay, isTrue);
  });

  test('a query is closed once at EOSE and no longer counts as open', () async {
    final request = binding(wireId: 'query', events: [], eoses: [], errors: []);
    pool.register(request);
    await pool.sendReq(request);
    final transport = factory.transports.single;
    final stats = pool.connections.single.stats;
    expect(stats.activeRequests, 1);

    transport.emit(jsonEncode(['EOSE', 'query']));
    await flush();
    expect(transport.sent.map(jsonDecode).last, ['CLOSE', 'query']);
    expect(stats.activeRequests, 0);

    pool.sendClose(request);
    pool.unregister('query');
    await flush();
    expect(transport.sent, hasLength(2));
  });

  test('a subscription stays open after EOSE until it is closed', () async {
    final request = binding(
      wireId: 'live',
      events: [],
      eoses: [],
      errors: [],
      closeOnEose: false,
    );
    pool.register(request);
    await pool.sendReq(request);
    final transport = factory.transports.single;
    final stats = pool.connections.single.stats;

    transport.emit(jsonEncode(['EOSE', 'live']));
    await flush();
    expect(transport.sent, hasLength(1));
    expect(stats.activeRequests, 1);

    pool.sendClose(request);
    pool.unregister('live');
    expect(stats.activeRequests, 0);
    await flush();
    expect(transport.sent.map(jsonDecode).last, ['CLOSE', 'live']);
  });

  test('a request the relay closed is not sent a CLOSE', () async {
    final request = binding(
      wireId: 'refused',
      events: [],
      eoses: [],
      errors: [],
    );
    pool.register(request);
    await pool.sendReq(request);
    final transport = factory.transports.single;

    transport.emit(jsonEncode(['CLOSED', 'refused', 'blocked: no']));
    await flush();
    pool.sendClose(request);
    pool.unregister('refused');
    await flush();

    expect(transport.sent, hasLength(1));
    expect(pool.connections.single.stats.activeRequests, 0);
  });

  group('answers from a connection the request was not sent on', () {
    final others = {
      'another relay': RelayConnectionKey.anonymous('wss://other.test'),
      'another identity on the relay': RelayConnectionKey.authenticated(
        _url,
        'b' * 64,
      ),
    };

    for (final MapEntry(key: name, value: other) in others.entries) {
      test('$name cannot add to, end or refuse it', () async {
        final events = <Nip01Event>[];
        final eoses = <String>[];
        final errors = <Object>[];
        final request = binding(
          wireId: 'victim',
          events: events,
          eoses: eoses,
          errors: errors,
        );
        pool.register(request);
        await pool.sendReq(request);
        await pool.connect(other);
        final [asked, stranger] = factory.transports;
        String event(String content) => jsonEncode([
          'EVENT',
          'victim',
          Nip01EventModel.fromEntity(note(content)).toJson(),
        ]);

        stranger.emit(event('injected'));
        stranger.emit(jsonEncode(['EOSE', 'victim']));
        stranger.emit(jsonEncode(['CLOSED', 'victim', 'blocked: no']));
        await flush();

        expect(events, isEmpty);
        expect(eoses, isEmpty);
        expect(errors, isEmpty);
        expect(request.endedByRelay, isFalse);
        expect(asked.sent, hasLength(1));

        asked.emit(event('real'));
        asked.emit(jsonEncode(['EOSE', 'victim']));
        await flush();

        expect(events.single.content, 'real');
        expect(eoses, [_url]);
      });
    }
  });

  test('retired wire ids swallow late relay frames', () async {
    final events = <Nip01Event>[];
    final eoses = <String>[];
    final errors = <Object>[];
    final request = binding(
      wireId: 'retired',
      events: events,
      eoses: eoses,
      errors: errors,
    );
    pool.register(request);
    await pool.sendReq(request);
    pool.unregister(request.wireId);

    factory.transports.single.emit(
      jsonEncode([
        'EVENT',
        request.wireId,
        Nip01EventModel.fromEntity(note('late')).toJson(),
      ]),
    );
    await flush();
    expect(events, isEmpty);
  });

  test('a CLOSED with a non-text message ends the request', () async {
    final errors = <Object>[];
    final request = binding(
      wireId: 'closed',
      events: [],
      eoses: [],
      errors: errors,
    );
    pool.register(request);
    await pool.sendReq(request);

    factory.transports.single.emit(jsonEncode(['CLOSED', 'closed', 42]));
    await flush();

    expect(errors, ['closed']);
    expect(request.endedByRelay, isTrue);
  });

  test('NOTICE reaches listeners registered by the coordinator', () async {
    final notices = <String>[];
    pool.addNoticeListener((url, message) => notices.add('$url: $message'));
    await pool.connect(RelayConnectionKey.anonymous(_url));

    factory.transports.single.emit(jsonEncode(['NOTICE', 'busy']));
    await flush();

    expect(notices, ['$_url: busy']);
  });

  test('reconnect replays open REQs; failed reconnect ends them', () async {
    final events = <Nip01Event>[];
    final eoses = <String>[];
    final errors = <Object>[];
    final request = binding(
      wireId: 'subscription',
      events: events,
      eoses: eoses,
      errors: errors,
      closeOnEose: false,
    );
    pool.register(request);
    await pool.sendReq(request);
    final transport = factory.transports.single;

    factory.onReconnect?.call();
    await flush();
    expect(transport.sent.length, 2);
    expect(jsonDecode(transport.sent.last)[1], request.wireId);

    transport.open = false;
    factory.onDisconnect?.call(null, null, 'gone');
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(errors, hasLength(1));
    expect(errors.single, isA<StateError>());
    expect(request.endedByRelay, isTrue);
  });

  test('waitForRequestSent covers live subscriptions after EOSE', () async {
    final request = binding(
      wireId: 'pool-live',
      events: [],
      eoses: [],
      errors: [],
      closeOnEose: false,
    );
    pool.register(request);
    final waiting = pool.waitForRequestSent(
      'request',
      const Duration(seconds: 1),
    );
    expect(await pool.sendReq(request), isNull);
    await waiting;

    // NWC reuses its response subscription for every request: EOSE must not
    // make it look unsent.
    factory.transports.single.emit(jsonEncode(['EOSE', 'pool-live']));
    await flush();
    await pool.waitForRequestSent('request', const Duration(milliseconds: 50));

    pool.unregister('pool-live');
    await expectLater(
      pool.waitForRequestSent('request', const Duration(milliseconds: 50)),
      throwsA(isA<TimeoutException>()),
    );
  });
}
