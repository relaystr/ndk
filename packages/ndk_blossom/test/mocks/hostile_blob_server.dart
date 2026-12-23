import 'dart:async';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

/// Answers every request with [handler], on a free port.
class HostileBlobServer {
  final HttpServer _server;
  final List<Request> requests;

  HostileBlobServer._(this._server, this.requests);

  static Future<HostileBlobServer> start(
    FutureOr<Response> Function(Request request) handler,
  ) async {
    final requests = <Request>[];
    final server = await shelf_io.serve(
      (request) {
        requests.add(request);
        return handler(request);
      },
      InternetAddress.loopbackIPv4,
      0,
    );
    return HostileBlobServer._(server, requests);
  }

  String get url => 'http://127.0.0.1:${_server.port}';

  int count(String method) => requests.where((r) => r.method == method).length;

  Future<void> stop() => _server.close(force: true);
}

/// A body that never ends, and tells when the client stopped reading it.
class EndlessBody {
  final _cancelled = Completer<void>();

  Future<void> get cancelled =>
      _cancelled.future.timeout(const Duration(seconds: 5));

  Stream<List<int>> read() async* {
    try {
      while (true) {
        yield List.filled(1024, 7);
        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      if (!_cancelled.isCompleted) _cancelled.complete();
    }
  }
}
