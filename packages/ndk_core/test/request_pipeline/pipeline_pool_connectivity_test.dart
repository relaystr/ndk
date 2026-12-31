import 'dart:async';
import 'dart:convert';

import 'package:ndk_core/ndk_core.dart';
import 'package:test/test.dart';

const _url = 'wss://pool.test';
final _key = RelayConnectionKey.anonymous(_url);

void main() {
  late _Factory factory;
  late PipelineRelayPool pool;

  setUp(() {
    factory = _Factory();
    pool = PipelineRelayPool(
      transportFactory: factory,
      connectTimeout: const Duration(milliseconds: 50),
      reconnectGiveUpTimeout: const Duration(milliseconds: 300),
    );
  });

  tearDown(() => pool.closeAll());

  Future<void> settle([int milliseconds = 20]) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));

  Future<List<Object>> openRequest(String wireId) async {
    final errors = <Object>[];
    final request = PipelineRelayRequest(
      requestId: 'request',
      planVersion: 'request:initial',
      subrequestIndex: 1,
      subrequestTotal: 1,
      wireId: wireId,
      key: _key,
      filters: [
        Filter(kinds: const [1]),
      ],
      auth: null,
      closeOnEose: false,
      onEvent: (_, _) {},
      onEose: (_) {},
      onClosed: (message, _) => errors.add(message ?? 'closed'),
      onError: (error, _) => errors.add(error ?? 'error'),
    );
    pool.register(request);
    await pool.sendReq(request);
    return errors;
  }

  test('tells which relays are connected as that changes', () async {
    final changes = <Set<String>>[];
    pool.connectedRelayUrlChanges.listen(changes.add);
    expect(pool.connectedRelayUrls, isEmpty);

    await pool.connect(_key);
    await settle();
    expect(changes.last, {_url});
    expect(pool.connectedRelayUrls, {_url});

    factory.transports.single.drop();
    await settle();
    expect(changes.last, isEmpty);

    factory.transports.single.restore();
    await settle();
    expect(changes.last, {_url});

    await pool.closeConnection(_key);
    await settle();
    expect(changes.last, isEmpty);
  });

  test('remembers how connection attempts went', () async {
    expect(pool.relayHealth, isEmpty);

    await pool.connect(_key);
    await settle();
    var health = pool.relayHealth[_url]!;
    expect((health.successes, health.failures), (1, 0));
    expect(health.isConnected, isTrue);

    factory.transports.single.drop();
    await settle();
    health = pool.relayHealth[_url]!;
    expect((health.successes, health.failures), (1, 1));
    expect(health.isConnected, isFalse);
    expect(health.failureRate, 0.5);

    for (var round = 0; round < 40; round++) {
      factory.transports.single
        ..restore()
        ..drop();
    }
    health = pool.relayHealth[_url]!;
    expect(health.successes + health.failures, lessThanOrEqualTo(17));
    expect((health.successes, health.failures), (5, 5));

    await pool.closeConnection(_key);
    expect(pool.relayHealth[_url]?.isConnected, isFalse);
  });

  test('says why a connection did not open, to everybody waiting', () async {
    factory.opensOnCreation = false;

    final waiting = [
      for (var i = 0; i < 2; i++) pool.tryConnect(_key, failFast: true),
    ];
    await settle();
    factory.transports.single.fail(StateError('refused'));

    expect(await Future.wait(waiting), everyElement('Bad state: refused'));
    expect(factory.transports, hasLength(1));
    final health = pool.relayHealth[_url];
    expect((health?.successes, health?.failures), (0, 1));

    expect(
      await pool.tryConnect(
        _key,
        connectTimeout: const Duration(milliseconds: 20),
      ),
      'no connection within 20 ms',
    );
    factory.opensOnCreation = true;
    expect(await pool.tryConnect(_key), isNull);
  });

  test('a relay stays connected while one of its connections is', () async {
    final bound = RelayConnectionKey.authenticated(_url, 'a' * 64);
    await pool.connect(_key);
    await pool.connect(bound);

    await pool.closeConnection(_key);
    expect(pool.connectedRelayUrls, {_url});
    await pool.closeConnection(bound);
    expect(pool.connectedRelayUrls, isEmpty);
  });

  test('reconnecting replaces only what is down and replays its '
      'requests', () async {
    await openRequest('sub');
    await pool.reconnectDropped();
    expect(factory.transports, hasLength(1));

    factory.transports.single.drop();
    await pool.reconnectDropped();
    await settle();

    expect(factory.transports, hasLength(2));
    expect(factory.transports.first.closed, isTrue);
    expect(factory.transports.last.requests, ['sub']);
  });

  test('a request survives a replacement that takes long to open', () async {
    final errors = await openRequest('sub');
    factory.transports.single.drop();
    factory.opensOnCreation = false;

    expect(await pool.connect(_key), isFalse);
    await settle(50);
    expect(errors, isEmpty);

    factory.transports.last.restore();
    await settle(300);
    expect(factory.transports.last.requests, ['sub']);
    expect(errors, isEmpty);
  });

  test('a request fails once its relay stays away', () async {
    final errors = await openRequest('sub');
    factory.transports.single.drop();
    factory.opensOnCreation = false;

    expect(await pool.connect(_key), isFalse);
    await settle(700);
    expect(errors, isNotEmpty);
  });
}

class _Factory implements NostrTransportFactory {
  final List<_Transport> transports = [];
  bool opensOnCreation = true;

  @override
  NostrTransport call(
    String url, {
    Function? onReconnect,
    Function(int?, Object?, String?)? onDisconnect,
  }) {
    final transport = _Transport(opensOnCreation, onReconnect, onDisconnect);
    transports.add(transport);
    return transport;
  }
}

class _Transport implements NostrTransport {
  final Function? _onReconnect;
  final Function(int?, Object?, String?)? _onDisconnect;
  final _incoming = StreamController<dynamic>.broadcast();
  final List<String> requests = [];
  bool _open;
  bool closed = false;

  _Transport(this._open, this._onReconnect, this._onDisconnect);

  void drop() {
    _open = false;
    _onDisconnect?.call(1006, null, 'gone');
  }

  void fail(Object error) => _onDisconnect?.call(null, error, null);

  void restore() {
    _open = true;
    _onReconnect?.call();
  }

  @override
  Future<void> ready = Future.value();

  @override
  bool isOpen() => _open;

  @override
  bool isConnecting() => !_open && !closed;

  @override
  Future<void> close() async {
    closed = true;
    _open = false;
    await _incoming.close();
  }

  @override
  void send(dynamic data) {
    final frame = jsonDecode(data as String) as List<dynamic>;
    if (frame[0] == 'REQ') requests.add(frame[1] as String);
  }

  @override
  StreamSubscription listen(
    void Function(dynamic) onData, {
    Function? onError,
    void Function()? onDone,
  }) => _incoming.stream.listen(onData, onError: onError, onDone: onDone);

  @override
  int? closeCode() => null;

  @override
  String? closeReason() => null;
}
