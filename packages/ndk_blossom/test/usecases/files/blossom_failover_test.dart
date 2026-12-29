import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:ndk/ndk.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../../mocks/hostile_blob_server.dart';
import '../../mocks/mock_event_verifier.dart';

const int chunkSize = 1000;
const int fileChunkSize = 1024 * 1024;

void main() {
  late Ndk ndk;
  late Blossom blossom;
  late Directory tempDir;
  late String outputPath;

  final blob = Uint8List.fromList(List.generate(4500, (i) => i % 251));
  final sha = sha256.convert(blob).toString();
  final other = Uint8List.fromList(blob.reversed.toList());

  final largeBlob = Uint8List.fromList(
    List.generate(3 * fileChunkSize + 7, (i) => i % 251),
  );
  final largeSha = sha256.convert(largeBlob).toString();
  final largeOther = Uint8List.fromList(largeBlob.reversed.toList());

  setUp(() async {
    ndk = Ndk(
      NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: MemCacheManager(),
        bootstrapRelays: const [],
      ),
    );
    blossom = ndk.blossom;
    tempDir = await Directory.systemTemp.createTemp('blossom_failover_');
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

  Future<HostileBlobServer> serveRanges(
    List<int> data, {
    bool Function(int start)? failsAt,
    Response Function()? failure,
  }) => serve((request) {
    final range = RegExp(r'^bytes=(\d+)-(\d+)$')
        .firstMatch(request.headers['range'] ?? '');
    if (range == null) {
      return Response.ok(data, headers: {'accept-ranges': 'bytes'});
    }
    final start = int.parse(range.group(1)!);
    final end = int.parse(range.group(2)!);
    if (failsAt != null && failsAt(start)) {
      return failure?.call() ?? Response.internalServerError();
    }
    if (end >= data.length) return Response(416);
    return Response(
      206,
      body: data.sublist(start, end + 1),
      headers: {'content-range': 'bytes $start-$end/${data.length}'},
    );
  });

  Future<HostileBlobServer> serveWhole(List<int> data) =>
      serve((_) => Response.ok(data));

  Future<HostileBlobServer> serveNothing() =>
      serve((_) => Response.notFound('nope'));

  List<String> urls(List<HostileBlobServer> servers) =>
      servers.map((server) => server.url).toList();

  List<String?> ranges(HostileBlobServer server) => server.requests
      .where((request) => request.method == 'GET')
      .map((request) => request.headers['range'])
      .toList();

  Future<List<int>> download(
    List<HostileBlobServer> servers, {
    List<int>? into,
    int size = chunkSize,
    int? maxBytes,
  }) async {
    final bytes = into ?? <int>[];
    final stream = await blossom.getBlobStream(
      sha256: sha,
      serverUrls: urls(servers),
      chunkSize: size,
      maxBytes: maxBytes,
    );
    await for (final chunk in stream) {
      bytes.addAll(chunk.data);
    }
    return bytes;
  }

  Matcher hashMismatch(HostileBlobServer server) => throwsA(
    isA<BlossomHashMismatchException>().having(
      (e) => e.serverUrl,
      'serverUrl',
      server.url,
    ),
  );

  group('getBlobStream, before the first chunk', () {
    test('moves on from a server that fails every GET', () async {
      final failing = await serveRanges(blob, failsAt: (_) => true);
      final good = await serveRanges(blob);

      expect(await download([failing, good]), blob);
      expect(failing.count('GET'), 1);
    });

    test('moves on to a server without range support', () async {
      final failing = await serveRanges(blob, failsAt: (_) => true);
      final good = await serveWhole(blob);

      expect(await download([failing, good]), blob);
      expect(await download([good, failing]), blob);
    });

    test('moves on from an error page announced as the blob', () async {
      final wrong = await serveRanges(other.sublist(0, 300));
      final good = await serveRanges(blob);

      expect(await download([wrong, good]), blob);
    });

    test('does not ask a dead server twice before a live one', () async {
      final dead = await serveNothing();
      final failing = await serveRanges(blob, failsAt: (_) => true);
      final good = await serveRanges(blob);

      expect(await download([dead, failing, good]), blob);
      expect(dead.count('HEAD'), 1);
    });

    test('says what went wrong when no server has the blob', () async {
      final wrong = await serveRanges(other);
      final failing = await serveRanges(blob, failsAt: (_) => true);
      final missing = await serveNothing();

      for (final servers in [
        [wrong, failing, missing],
        [missing, failing, wrong],
      ]) {
        await expectLater(
          download(servers, size: other.length),
          hashMismatch(wrong),
        );
      }
      await expectLater(
        download([failing, missing]),
        throwsA(
          isA<Exception>().having(
            (e) => 'Failed to get blob'.allMatches('$e').length,
            'mentions of the failure',
            1,
          ),
        ),
      );
    });

    test('says too large when the only other blob is over the limit', () async {
      final failing = await serveRanges(blob, failsAt: (_) => true);
      final large = await serveRanges(Uint8List(blob.length + 1));

      await expectLater(
        download([failing, large], maxBytes: blob.length),
        throwsA(isA<BlossomBlobTooLargeException>()),
      );
    });
  });

  group('getBlobStream, after some chunks', () {
    test('asks the next server for the range that failed', () async {
      final failing = await serveRanges(
        blob,
        failsAt: (start) => start >= 2000,
      );
      final good = await serveRanges(blob);

      expect(await download([failing, good]), blob);
      expect(ranges(failing), [
        'bytes=0-999',
        'bytes=1000-1999',
        'bytes=2000-2999',
      ]);
      expect(ranges(good), [
        'bytes=2000-2999',
        'bytes=3000-3999',
        'bytes=4000-4499',
      ]);
    });

    test('comes back to a server that failed once', () async {
      final first = await serveRanges(blob, failsAt: (start) => start == 1000);
      final second = await serveRanges(blob, failsAt: (start) => start == 3000);

      expect(await download([first, second]), blob);
    });

    test('moves on from an answer that is not the range', () async {
      for (final failure in [
        () => Response(206, body: Uint8List(10)),
        () => Response.ok(other),
      ]) {
        final failing = await serveRanges(
          blob,
          failsAt: (start) => start == 1000,
          failure: failure,
        );
        final good = await serveRanges(blob);

        expect(await download([failing, good]), blob);
      }
    });

    test('takes the rest from a server that sends the whole blob', () async {
      final failing = await serveRanges(
        blob,
        failsAt: (start) => start >= 1000,
      );
      final good = await serveWhole(blob);

      final stream = await blossom.getBlobStream(
        sha256: sha,
        serverUrls: urls([failing, good]),
        chunkSize: chunkSize,
        maxBytes: blob.length,
      );
      final chunks = await stream.toList();

      expect(chunks, hasLength(2));
      expect(chunks.expand((chunk) => chunk.data), blob);
      expect(chunks.last.contentLength, 3500);
      expect(chunks.last.contentRange, 'bytes 1000-4499/4500');
      expect(good.count('GET'), 1);
    });

    test('fails when the first chunks were not from the blob', () async {
      for (final good in [await serveRanges(blob), await serveWhole(blob)]) {
        final wrong = await serveRanges(other, failsAt: (start) => start > 0);
        final received = <int>[];

        await expectLater(
          download([wrong, good], into: received),
          hashMismatch(wrong),
        );
        expect(received.length, lessThan(blob.length));
      }
    });

    test('survives a whole blob shorter than what was emitted', () async {
      final short = Uint8List.fromList([1, 2, 3]);
      final wrong = await serveRanges(blob, failsAt: (start) => start > 0);
      final honest = await serveWhole(short);

      final stream = await blossom.getBlobStream(
        sha256: sha256.convert(short).toString(),
        serverUrls: urls([wrong, honest]),
        chunkSize: chunkSize,
      );

      await expectLater(stream.drain<void>(), hashMismatch(wrong));
    });

    test('fails when no server has the range', () async {
      final first = await serveRanges(blob, failsAt: (start) => start >= 1000);
      final second = await serveRanges(blob, failsAt: (start) => start >= 1000);
      final received = <int>[];

      await expectLater(
        download([first, second], into: received),
        throwsException,
      );
      expect(received, blob.sublist(0, 1000));
      expect(second.count('GET'), 1);
    });
  });

  group('downloadBlobToFile', () {
    Future<void> downloadToFile(List<HostileBlobServer> servers) =>
        blossom.downloadBlobToFile(
          sha256: largeSha,
          outputPath: outputPath,
          serverUrls: urls(servers),
        );

    test('moves on from a server that fails every GET', () async {
      final failing = await serveRanges(largeBlob, failsAt: (_) => true);
      final good = await serveRanges(largeBlob);

      await downloadToFile([failing, good]);

      expect(await File(outputPath).readAsBytes(), largeBlob);
    });

    test('goes on from the range that failed', () async {
      final failing = await serveRanges(
        largeBlob,
        failsAt: (start) => start >= 2 * fileChunkSize,
      );
      final good = await serveRanges(largeBlob);

      await downloadToFile([failing, good]);

      expect(await File(outputPath).readAsBytes(), largeBlob);
      expect(good.count('GET'), 2);
    });

    test('starts again when the bytes are not the blob', () async {
      final good = await serveRanges(largeBlob);
      final goodWithoutRanges = await serveWhole(largeBlob);
      final wrong = await serveRanges(largeOther);
      final wrongThenFailing = await serveRanges(
        largeOther,
        failsAt: (start) => start > 0,
      );

      for (final servers in [
        [wrong, good],
        [wrong, goodWithoutRanges],
        [wrongThenFailing, good],
        [wrongThenFailing, goodWithoutRanges],
        [wrongThenFailing, wrong, good],
        [goodWithoutRanges, wrongThenFailing, wrong],
      ]) {
        await downloadToFile(servers);

        expect(await File(outputPath).readAsBytes(), largeBlob);
        await File(outputPath).delete();
      }
    });

    test('gives up once every server was tried', () async {
      final wrong = await serveRanges(largeOther);
      final alsoWrong = await serveRanges(largeOther);
      final failing = await serveRanges(
        largeBlob,
        failsAt: (start) => start > 0,
      );
      final missing = await serveNothing();

      for (final servers in [
        [wrong, missing],
        [wrong, failing],
        [wrong, alsoWrong, missing],
        [wrong, wrong],
      ]) {
        await expectLater(downloadToFile(servers), hashMismatch(wrong));
        expect(await File(outputPath).exists(), false);
      }
    });

    test('does not download again when the file cannot be written', () async {
      final first = await serveRanges(largeBlob);
      final second = await serveRanges(largeBlob);

      await expectLater(
        blossom.downloadBlobToFile(
          sha256: largeSha,
          outputPath: tempDir.path,
          serverUrls: urls([first, second]),
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(second.requests, isEmpty);
    });

    test('Files.downloadToFile moves on too', () async {
      final failing = await serveRanges(largeBlob, failsAt: (_) => true);
      final good = await serveRanges(largeBlob);

      await ndk.files.downloadToFile(
        url: '${failing.url}/$largeSha',
        outputPath: outputPath,
        serverUrls: urls([failing, good]),
      );

      expect(await File(outputPath).readAsBytes(), largeBlob);
    });
  });
}
