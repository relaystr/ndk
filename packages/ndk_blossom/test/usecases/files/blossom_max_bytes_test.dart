import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:ndk/ndk.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../../mocks/hostile_blob_server.dart';
import '../../mocks/mock_event_verifier.dart';

const int maxBytes = 4096;

void main() {
  late Ndk ndk;
  late Blossom blossom;
  late Files files;
  late Directory tempDir;
  late String outputPath;

  final small = Uint8List.fromList(List.generate(3000, (i) => i % 256));
  final sha = sha256.convert(small).toString();

  setUp(() async {
    ndk = Ndk(
      NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: MemCacheManager(),
        bootstrapRelays: const [],
      ),
    );
    blossom = ndk.blossom;
    files = ndk.files;
    tempDir = await Directory.systemTemp.createTemp('blossom_max_bytes_');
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

  Future<HostileBlobServer> serveChunked(List<int> data) =>
      serve((_) => Response.ok(Stream.value(data)));

  Response ranged(Request request, Uint8List data) {
    final range = RegExp(r'bytes=(\d+)-(\d+)')
        .firstMatch(request.headers['range'] ?? '');
    if (range == null) {
      return Response.ok(data, headers: {'accept-ranges': 'bytes'});
    }
    final start = int.parse(range.group(1)!);
    final end = int.parse(range.group(2)!);
    return Response(206, body: data.sublist(start, end + 1));
  }

  Matcher tooLarge({int? contentLength}) => throwsA(
    isA<BlossomBlobTooLargeException>()
        .having((e) => e.maxBytes, 'maxBytes', maxBytes)
        .having((e) => e.contentLength, 'contentLength', contentLength),
  );

  group('getBlob', () {
    test('returns a blob within the limit', () async {
      final server = await serveChunked(small);

      final blob = await blossom.getBlob(
        sha256: sha,
        serverUrls: [server.url],
        maxBytes: small.length,
      );

      expect(blob.data, small);
    });

    test('tells the announced size of a blob over the limit', () async {
      final server = await serve((_) => Response.ok(Uint8List(maxBytes + 1)));

      await expectLater(
        blossom.getBlob(
          sha256: sha,
          serverUrls: [server.url],
          maxBytes: maxBytes,
        ),
        tooLarge(contentLength: maxBytes + 1),
      );
    });

    test('cancels an endless blob that announces no size', () async {
      final body = EndlessBody();
      final server = await serve((_) => Response.ok(body.read()));

      await expectLater(
        blossom.getBlob(
          sha256: sha,
          serverUrls: [server.url],
          maxBytes: maxBytes,
        ),
        tooLarge(),
      );
      await body.cancelled;
    });

    test('moves on to a server whose blob fits', () async {
      final hostile = await serve((_) => Response.ok(EndlessBody().read()));
      final honest = await serveChunked(small);

      final blob = await blossom.getBlob(
        sha256: sha,
        serverUrls: [hostile.url, honest.url],
        maxBytes: maxBytes,
      );

      expect(blob.data, small);
    });

    test('says too large even when another server has no blob', () async {
      final large = await serve((_) => Response.ok(Uint8List(maxBytes + 1)));
      final missing = await serve((_) => Response.notFound('nope'));

      for (final serverUrls in [
        [large.url, missing.url],
        [missing.url, large.url],
      ]) {
        await expectLater(
          blossom.getBlob(
            sha256: sha,
            serverUrls: serverUrls,
            maxBytes: maxBytes,
          ),
          tooLarge(contentLength: maxBytes + 1),
        );
      }
    });

    test('does not say too large when the blob is only missing', () async {
      final missing = await serve((_) => Response.notFound('nope'));

      await expectLater(
        blossom.getBlob(
          sha256: sha,
          serverUrls: [missing.url],
          maxBytes: maxBytes,
        ),
        throwsA(isNot(isA<BlossomBlobTooLargeException>())),
      );
    });
  });

  group('getBlobStream', () {
    test('streams a ranged blob within the limit', () async {
      final server = await serve((request) => ranged(request, small));

      final stream = await blossom.getBlobStream(
        sha256: sha,
        serverUrls: [server.url],
        chunkSize: 1000,
        maxBytes: small.length,
      );
      final chunks = await stream.map((chunk) => chunk.data).toList();

      expect(chunks, hasLength(3));
      expect(chunks.expand((chunk) => chunk), small);
    });

    test('picks a server whose announced size fits', () async {
      final large = await serve(
        (request) => ranged(request, Uint8List(maxBytes + 1)),
      );
      final fitting = await serve((request) => ranged(request, small));

      final stream = await blossom.getBlobStream(
        sha256: sha,
        serverUrls: [large.url, fitting.url],
        chunkSize: 1000,
        maxBytes: maxBytes,
      );

      expect((await stream.toList()).expand((chunk) => chunk.data), small);
      expect(large.count('GET'), 0);
    });

    test('refuses a blob announced over the limit', () async {
      final server = await serve(
        (request) => ranged(request, Uint8List(maxBytes + 1)),
      );

      await expectLater(
        blossom.getBlobStream(
          sha256: sha,
          serverUrls: [server.url],
          maxBytes: maxBytes,
        ),
        tooLarge(contentLength: maxBytes + 1),
      );
    });

    test('refuses an endless blob without range support', () async {
      final body = EndlessBody();
      final server = await serve(
        (request) => Response.ok(request.method == 'HEAD' ? '' : body.read()),
      );

      await expectLater(
        blossom.getBlobStream(
          sha256: sha,
          serverUrls: [server.url],
          maxBytes: maxBytes,
        ),
        tooLarge(),
      );
      await body.cancelled;
    });

    test('emits nothing over the limit when the range is ignored', () async {
      final server = await serve(
        (request) => request.method == 'HEAD'
            ? Response.ok(
                null,
                headers: {'accept-ranges': 'bytes', 'content-length': '4000'},
              )
            : Response.ok(Stream.value(Uint8List(maxBytes + 1))),
      );
      var received = 0;

      final stream = await blossom.getBlobStream(
        sha256: sha,
        serverUrls: [server.url],
        chunkSize: 1000,
        maxBytes: maxBytes,
      );
      await expectLater(
        stream.forEach((chunk) => received += chunk.data.length),
        tooLarge(contentLength: 4000),
      );

      expect(received, 0);
    });
  });

  group('to a file', () {
    test('downloadBlobToFile writes a blob within the limit', () async {
      final server = await serve((request) => ranged(request, small));

      await blossom.downloadBlobToFile(
        sha256: sha,
        outputPath: outputPath,
        serverUrls: [server.url],
        maxBytes: maxBytes,
      );

      expect(await File(outputPath).readAsBytes(), small);
    });

    test('downloadBlobToFile leaves no file over the limit', () async {
      final server = await serve(
        (request) => request.method == 'HEAD'
            ? Response.ok(
                null,
                headers: {'accept-ranges': 'bytes', 'content-length': '4000'},
              )
            : Response(206, body: Stream.value(Uint8List(maxBytes + 1))),
      );

      await expectLater(
        blossom.downloadBlobToFile(
          sha256: sha,
          outputPath: outputPath,
          serverUrls: [server.url],
          maxBytes: maxBytes,
        ),
        tooLarge(contentLength: 4000),
      );

      expect(await File(outputPath).exists(), false);
    });

    test('directDownloadToFile leaves no file over the limit', () async {
      final body = EndlessBody();
      final server = await serve((_) => Response.ok(body.read()));

      await expectLater(
        blossom.directDownloadToFile(
          url: Uri.parse(server.url),
          outputPath: outputPath,
          maxBytes: maxBytes,
        ),
        tooLarge(),
      );

      await body.cancelled;
      expect(await File(outputPath).exists(), false);
    });
  });

  group('Files', () {
    test('download applies the limit to a blossom url', () async {
      final server = await serveChunked(Uint8List(maxBytes + 1));

      await expectLater(
        files.download(
          url: '${server.url}/$sha',
          serverUrls: [server.url],
          maxBytes: maxBytes,
        ),
        tooLarge(),
      );
    });

    test('download applies the limit to a plain url', () async {
      final server = await serve((_) => Response.ok(Uint8List(maxBytes + 1)));

      await expectLater(
        files.download(url: '${server.url}/image.png', maxBytes: maxBytes),
        tooLarge(contentLength: maxBytes + 1),
      );
    });

    test('downloadToFile applies the limit to both kinds of url', () async {
      final server = await serveChunked(Uint8List(maxBytes + 1));

      for (final path in [sha, 'image.png']) {
        await expectLater(
          files.downloadToFile(
            url: '${server.url}/$path',
            outputPath: outputPath,
            serverUrls: [server.url],
            maxBytes: maxBytes,
          ),
          tooLarge(),
        );
        expect(await File(outputPath).exists(), false);
      }
    });
  });
}
