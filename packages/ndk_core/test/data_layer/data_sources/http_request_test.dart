import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:ndk_core/data_layer/data_sources/http_request.dart';
import 'package:test/test.dart';

void main() {
  late HttpServer server;
  late http.Client client;
  late HttpRequestDS httpDS;
  late Completer<void> disconnected;

  Stream<List<int>> endless() async* {
    try {
      while (true) {
        yield List.filled(1024, 7);
        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      disconnected.complete();
    }
  }

  Future<Uri> serve({
    required Stream<List<int>> Function() body,
    int statusCode = 200,
    int contentLength = -1,
  }) async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      final response = request.response
        ..statusCode = statusCode
        ..contentLength = contentLength
        ..headers.set('x-reason', 'because')
        ..headers.contentType = ContentType.text;
      try {
        await response.addStream(body());
        await response.close();
      } on HttpException catch (_) {
      } on SocketException catch (_) {}
    });
    return Uri.parse('http://127.0.0.1:${server.port}/blob');
  }

  Matcher tooLarge({required int maxBytes, required int? contentLength}) =>
      isA<HttpResponseTooLargeException>()
          .having((e) => e.maxBytes, 'maxBytes', maxBytes)
          .having((e) => e.contentLength, 'contentLength', contentLength);

  setUp(() {
    client = http.Client();
    httpDS = HttpRequestDS(client);
    disconnected = Completer<void>();
  });

  tearDown(() => client.close());

  Future<void> expectDisconnected() =>
      disconnected.future.timeout(const Duration(seconds: 5));

  group('get with maxBytes', () {
    test('returns a body of exactly maxBytes', () async {
      final url = await serve(
        body: () => Stream.fromIterable([
          [1, 2],
          [3, 4],
        ]),
      );

      final response = await httpDS.get(url: url, maxBytes: 4);

      expect(response.bodyBytes, [1, 2, 3, 4]);
      expect(response.statusCode, 200);
      expect(response.headers['content-type'], contains('text/plain'));
    });

    test('cancels when the announced size is over', () async {
      final url = await serve(body: endless, contentLength: 500 * 1024 * 1024);

      await expectLater(
        httpDS.get(url: url, maxBytes: 4096),
        throwsA(tooLarge(maxBytes: 4096, contentLength: 500 * 1024 * 1024)),
      );
      await expectDisconnected();
    });

    test('cancels an endless body that announces no size', () async {
      final url = await serve(body: endless);

      await expectLater(
        httpDS.get(url: url, maxBytes: 4096),
        throwsA(tooLarge(maxBytes: 4096, contentLength: null)),
      );
      await expectDisconnected();
    });

    test('does not read the endless body of an error', () async {
      final url = await serve(body: endless, statusCode: 404);

      await expectLater(
        httpDS.get(url: url, maxBytes: 4096),
        throwsA(
          isA<HttpRequestException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.headers['x-reason'], 'x-reason', 'because'),
        ),
      );
      await expectDisconnected();
    });
  });

  group('getStream', () {
    test('emits the whole body without maxBytes', () async {
      final url = await serve(body: () => Stream.value(List.filled(5000, 1)));

      final chunks = await httpDS.getStream(url: url).toList();

      expect(chunks.expand((chunk) => chunk), hasLength(5000));
    });

    test('never emits more than maxBytes', () async {
      final url = await serve(body: endless);
      var received = 0;

      await expectLater(
        httpDS
            .getStream(url: url, maxBytes: 4096)
            .forEach((chunk) => received += chunk.length),
        throwsA(tooLarge(maxBytes: 4096, contentLength: null)),
      );

      expect(received, lessThanOrEqualTo(4096));
      await expectDisconnected();
    });

    test('releases the connection of an error', () async {
      final url = await serve(body: endless, statusCode: 500);

      await expectLater(
        httpDS.getStream(url: url).drain<void>(),
        throwsA(isA<HttpRequestException>()),
      );
      await expectDisconnected();
    });
  });
}
