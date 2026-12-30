import 'dart:async';
import 'dart:convert';

import 'package:ndk_core/ndk_core.dart';

/// Answers an EVENT with the frame returned, or not at all when null.
typedef EventAnswer = List<Object?>? Function(
  FakeRelaySocket socket,
  String eventId,
);

List<Object?> accept(FakeRelaySocket socket, String id) => ['OK', id, true, ''];

EventAnswer reject(String message) =>
    (socket, id) => ['OK', id, false, message];

List<Object?>? silent(FakeRelaySocket socket, String id) => null;

/// Transports to relays that exist only in memory.
class FakeRelays implements NostrTransportFactory {
  final Map<String, EventAnswer> answers = {};
  final Set<String> refused = {};
  final Map<String, Duration> opensAfter = {};
  final List<FakeRelaySocket> sockets = [];

  List<FakeRelaySocket> socketsOf(String url) =>
      sockets.where((socket) => socket.url == url).toList();

  int eventsAt(String url) =>
      socketsOf(url).fold(0, (count, socket) => count + socket.events.length);

  @override
  NostrTransport call(
    String url, {
    Function? onReconnect,
    Function(int?, Object?, String?)? onDisconnect,
  }) {
    final socket = FakeRelaySocket(this, url, onDisconnect);
    sockets.add(socket);
    return socket;
  }
}

class FakeRelaySocket implements NostrTransport {
  final FakeRelays relays;
  final String url;
  final Function(int?, Object?, String?)? onDisconnect;
  final StreamController<dynamic> _incoming = StreamController.broadcast();
  final List<String> events = [];
  final List<String> auths = [];
  bool authenticated = false;
  bool closed = false;
  bool _open = false;

  FakeRelaySocket(this.relays, this.url, this.onDisconnect) {
    ready = _connect();
  }

  @override
  late Future<void> ready;

  Future<void> _connect() async {
    await Future<void>.delayed(relays.opensAfter[url] ?? Duration.zero);
    if (relays.refused.contains(url)) {
      onDisconnect?.call(null, StateError('connection refused'), null);
    } else {
      _open = true;
    }
  }

  /// Closes the socket, and lets the reconnect that follows fail.
  Future<void> drop() async {
    _open = false;
    onDisconnect?.call(1006, null, 'gone');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    onDisconnect?.call(null, StateError('connection refused'), null);
  }

  void emit(List<Object?> frame) => _incoming.add(jsonEncode(frame));

  @override
  void send(dynamic data) {
    final frame = jsonDecode(data as String) as List<dynamic>;
    final id = (frame[1] as Map<String, dynamic>)['id'] as String;
    if (frame[0] == 'AUTH') {
      auths.add(id);
      authenticated = true;
      emit(['OK', id, true, '']);
      return;
    }
    events.add(id);
    final answer = (relays.answers[url] ?? accept)(this, id);
    if (answer != null) emit(answer);
  }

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
