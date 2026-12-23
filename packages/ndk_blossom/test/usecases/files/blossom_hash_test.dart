import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:ndk/ndk.dart';
import 'package:ndk_blossom/data_layer/repositories/blossom/blossom_impl.dart';
import 'package:ndk_blossom/ndk_blossom.dart';
import 'package:ndk_core/data_layer/data_sources/http_request.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../../mocks/hostile_blob_server.dart';
import '../../mocks/mock_event_verifier.dart';

const int chunkSize = 1000;

void main() {
  late Ndk ndk;
  late Blossom blossom;
  late Directory tempDir;
  late String outputPath;

  final blob = Uint8List.fromList(List.generate(2500, (i) => i % 251));
  final sha = sha256.convert(blob).toString();
  final other = Uint8List.fromList(blob.reversed.toList());
  final otherSha = sha256.convert(other).toString();

  setUp(() async {
    ndk = Ndk(
      NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: MemCacheManager(),
        bootstrapRelays: const [],
      ),
    );
    blossom = ndk.blossom;
    tempDir = await Directory.systemTemp.createTemp('blossom_hash_');
    outputPath = '${tempDir.path}/blob';
  });

  tearDown(() async {
    await ndk.destroy();
    await tempDir.delete(recursive: true);
  });

  Future<HostileBlobServer> serve(
    Response Function(Request request) handler,
  ) async {
    final server = await HostileBlobServer.start(handler);
    addTearDown(server.stop);
    return server;
  }

  Future<HostileBlobServer> serveWhole(List<int> data) =>
      serve((_) => Response.ok(data));

  Future<HostileBlobServer> serveRanges(List<int> data) => serve((request) {
    final range = RegExp(r'^bytes=(\d+)-(\d+)$')
        .firstMatch(request.headers['range'] ?? '');
    if (range == null) {
      return Response.ok(data, headers: {'accept-ranges': 'bytes'});
    }
    final start = int.parse(range.group(1)!);
    final end = int.parse(range.group(2)!);
    return Response(
      206,
      body: data.sublist(start, end + 1),
      headers: {'content-range': 'bytes $start-$end/${data.length}'},
    );
  });

  Matcher hashMismatch(HostileBlobServer server, List<int> received) => throwsA(
    isA<BlossomHashMismatchException>()
        .having((e) => e.serverUrl, 'serverUrl', server.url)
        .having((e) => e.expectedSha256, 'expectedSha256', sha)
        .having(
          (e) => e.actualSha256,
          'actualSha256',
          sha256.convert(received).toString(),
        ),
  );

  group('getBlob', () {
    test('moves on from a server that sends other bytes', () async {
      final good = await serveWhole(blob);

      for (final wrongBytes in [
        utf8.encode('<html>not the blob</html>'),
        blob.sublist(0, 2499),
        other,
        <int>[],
      ]) {
        final wrong = await serveWhole(wrongBytes);

        final response = await blossom.getBlob(
          sha256: sha,
          serverUrls: [wrong.url, good.url],
        );

        expect(response.data, blob);
        expect(wrong.count('GET'), 1);
      }
    });

    test('says which server sent other bytes when none has the blob', () async {
      final wrong = await serveWhole(other);
      final missing = await serve((_) => Response.notFound('nope'));

      for (final serverUrls in [
        [wrong.url, missing.url],
        [missing.url, wrong.url],
      ]) {
        await expectLater(
          blossom.getBlob(sha256: sha, serverUrls: serverUrls),
          hashMismatch(wrong, other),
        );
      }
    });

    test('accepts a hash in uppercase', () async {
      final server = await serveWhole(blob);

      final response = await blossom.getBlob(
        sha256: sha.toUpperCase(),
        serverUrls: [server.url],
      );

      expect(response.data, blob);
    });

    test('Files.download moves on too', () async {
      final wrong = await serveWhole(other);
      final good = await serveWhole(blob);

      final response = await ndk.files.download(
        url: '${wrong.url}/$sha',
        serverUrls: [wrong.url, good.url],
      );

      expect(response.data, blob);
    });
  });

  group('getBlob with a range', () {
    final repository = BlossomRepositoryImpl(
      client: HttpRequestDS(http.Client()),
      fileIO: createFileIO(),
    );

    test('returns a partial body as is', () async {
      final server = await serveRanges(blob);

      final response = await repository.getBlob(
        sha256: sha,
        serverUrls: [server.url],
        start: 10,
        end: 19,
      );

      expect(response.data, blob.sublist(10, 20));
    });

    test('checks a whole blob sent instead of the range', () async {
      final wrong = await serveWhole(other);
      final good = await serveRanges(blob);

      final response = await repository.getBlob(
        sha256: sha,
        serverUrls: [wrong.url, good.url],
        start: 10,
        end: 19,
      );

      expect(response.data, blob.sublist(10, 20));
    });
  });

  group('getBlobStream', () {
    Future<List<int>> received(
      HostileBlobServer server, {
      required Matcher failsWith,
      int size = chunkSize,
    }) async {
      final stream = await blossom.getBlobStream(
        sha256: sha,
        serverUrls: [server.url],
        chunkSize: size,
      );
      final bytes = <int>[];
      await expectLater(
        stream.forEach((chunk) => bytes.addAll(chunk.data)),
        failsWith,
      );
      return bytes;
    }

    test('fails before the last chunk of another blob', () async {
      final server = await serveRanges(other);

      expect(
        await received(server, failsWith: hashMismatch(server, other)),
        other.sublist(0, 2000),
      );
    });

    test('emits nothing of another blob that fits in one chunk', () async {
      final server = await serveRanges(other);

      expect(
        await received(
          server,
          failsWith: hashMismatch(server, other),
          size: other.length,
        ),
        isEmpty,
      );
    });

    test('emits nothing of another blob sent whole', () async {
      final server = await serve(
        (_) => Response.ok(other, headers: {'accept-ranges': 'bytes'}),
      );

      expect(
        await received(server, failsWith: hashMismatch(server, other)),
        isEmpty,
      );
    });

    test('accepts a hash in uppercase', () async {
      final server = await serveRanges(blob);

      final stream = await blossom.getBlobStream(
        sha256: sha.toUpperCase(),
        serverUrls: [server.url],
        chunkSize: chunkSize,
      );

      expect((await stream.toList()).expand((chunk) => chunk.data), blob);
    });

    test('does not trust an announced size of zero', () async {
      final empty = await serve(
        (_) => Response.ok(<int>[], headers: {'accept-ranges': 'bytes'}),
      );
      final good = await serveRanges(blob);

      final stream = await blossom.getBlobStream(
        sha256: sha,
        serverUrls: [empty.url, good.url],
        chunkSize: chunkSize,
      );

      expect((await stream.toList()).expand((chunk) => chunk.data), blob);
    });

    test('moves on when no server supports ranges', () async {
      final wrong = await serveWhole(other);
      final good = await serveWhole(blob);

      final stream = await blossom.getBlobStream(
        sha256: sha,
        serverUrls: [wrong.url, good.url],
      );

      expect((await stream.toList()).expand((chunk) => chunk.data), blob);
    });
  });

  group('downloadBlobToFile', () {
    test('leaves no file when the bytes are not the blob', () async {
      for (final server in [
        await serveRanges(other),
        await serveWhole(other),
      ]) {
        await expectLater(
          blossom.downloadBlobToFile(
            sha256: sha,
            outputPath: outputPath,
            serverUrls: [server.url],
          ),
          hashMismatch(server, other),
        );

        expect(await File(outputPath).exists(), false);
      }
    });

    test('writes a blob of several chunks', () async {
      final large = Uint8List.fromList(
        List.generate(3 * 1024 * 1024 + 7, (i) => i % 251),
      );
      final server = await serveRanges(large);

      await blossom.downloadBlobToFile(
        sha256: sha256.convert(large).toString(),
        outputPath: outputPath,
        serverUrls: [server.url],
      );

      expect(server.count('GET'), 4);
      expect(await File(outputPath).readAsBytes(), large);
    });
  });

  test('the exception names the server and both hashes', () {
    final message = BlossomHashMismatchException(
      serverUrl: 'https://example.com',
      expectedSha256: sha,
      actualSha256: otherSha,
    ).toString();

    expect(message, contains('https://example.com'));
    expect(message, contains(sha));
    expect(message, contains(otherSha));
  });
}
