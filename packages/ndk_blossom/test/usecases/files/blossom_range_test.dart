import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:ndk/ndk.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import '../../mocks/hostile_blob_server.dart';
import '../../mocks/mock_event_verifier.dart';

const int chunkSize = 1000;

typedef Range = ({int start, int end});

void main() {
  late Ndk ndk;
  late Blossom blossom;

  final blob = Uint8List.fromList(List.generate(2500, (i) => i % 251));
  final sha = sha256.convert(blob).toString();

  setUp(() {
    ndk = Ndk(
      NdkConfig(
        eventVerifier: MockEventVerifier(),
        cache: MemCacheManager(),
        bootstrapRelays: const [],
      ),
    );
    blossom = ndk.blossom;
  });

  tearDown(() => ndk.destroy());

  Response whole() => Response.ok(blob, headers: {'accept-ranges': 'bytes'});

  Response partial(Range range, {String? contentRange}) => Response(
    206,
    body: blob.sublist(range.start, range.end + 1),
    headers: {'content-range': ?contentRange},
  );

  String contentRangeOf(Range range) =>
      'bytes ${range.start}-${range.end}/${blob.length}';

  Future<HostileBlobServer> serve(Response Function(Range range) answer) async {
    final server = await HostileBlobServer.start((request) {
      if (request.method == 'HEAD') return whole();
      final match = RegExp(r'^bytes=(\d+)-(\d+)$')
          .firstMatch(request.headers['range'] ?? '');
      if (match == null) return whole();
      return answer((
        start: int.parse(match.group(1)!),
        end: int.parse(match.group(2)!),
      ));
    });
    addTearDown(server.stop);
    return server;
  }

  Future<List<int>> download(
    HostileBlobServer server, {
    int? maxBytes,
    void Function(BlobResponse chunk)? onChunk,
  }) async {
    final stream = await blossom.getBlobStream(
      sha256: sha,
      serverUrls: [server.url],
      chunkSize: chunkSize,
      maxBytes: maxBytes,
    );
    final bytes = <int>[];
    await for (final chunk in stream) {
      onChunk?.call(chunk);
      bytes.addAll(chunk.data);
    }
    return bytes;
  }

  Matcher rangeMismatch({required int start, required int end}) => throwsA(
    isA<BlossomRangeMismatchException>()
        .having((e) => e.start, 'start', start)
        .having((e) => e.end, 'end', end),
  );

  group('a server that ignores Range', () {
    test('gives the blob once', () async {
      final server = await serve((_) => whole());
      var chunks = 0;

      final bytes = await download(server, onChunk: (_) => chunks++);

      expect(bytes, blob);
      expect(chunks, 1);
      expect(server.count('GET'), 1);
    });

    test('gives a blob exactly at the limit', () async {
      final server = await serve((_) => whole());

      expect(await download(server, maxBytes: blob.length), blob);
    });

    test('downloadBlobToFile writes the blob once', () async {
      final tempDir = await Directory.systemTemp.createTemp('blossom_range_');
      addTearDown(() => tempDir.delete(recursive: true));
      final outputPath = '${tempDir.path}/blob';
      final large = Uint8List(3 * 1024 * 1024);
      final server = await HostileBlobServer.start(
        (_) => Response.ok(large, headers: {'accept-ranges': 'bytes'}),
      );
      addTearDown(server.stop);

      await blossom.downloadBlobToFile(
        sha256: sha256.convert(large).toString(),
        outputPath: outputPath,
        serverUrls: [server.url],
      );

      expect(await File(outputPath).length(), large.length);
    });

    test('fails when it starts to after a first range', () async {
      final server = await serve(
        (range) => range.start == 0
            ? partial(range, contentRange: contentRangeOf(range))
            : whole(),
      );

      for (final maxBytes in [null, blob.length]) {
        final received = <int>[];
        await expectLater(
          download(
            server,
            maxBytes: maxBytes,
            onChunk: (chunk) => received.addAll(chunk.data),
          ),
          rangeMismatch(start: 1000, end: 1999),
        );
        expect(received, blob.sublist(0, chunkSize));
      }
    });
  });

  group('a server that answers 206', () {
    test('gives the blob range by range', () async {
      final server = await serve(
        (range) => partial(range, contentRange: contentRangeOf(range)),
      );

      expect(await download(server), blob);
      expect(server.count('GET'), 3);
    });

    test('may leave out Content-Range or the total size', () async {
      final silent = await serve(partial);
      final unknownTotal = await serve(
        (range) =>
            partial(range, contentRange: 'bytes ${range.start}-${range.end}/*'),
      );

      expect(await download(silent), blob);
      expect(await download(unknownTotal), blob);
    });

    test('fails on a body of the wrong length', () async {
      for (final extra in [-1, 1]) {
        final server = await serve(
          (range) => Response(
            206,
            body: Uint8List(range.end - range.start + 1 + extra),
            headers: {'content-range': contentRangeOf(range)},
          ),
        );

        await expectLater(download(server), rangeMismatch(start: 0, end: 999));
      }
    });

    test('fails on another range, another blob size or nonsense', () async {
      for (final contentRange in [
        'bytes 1-1000/2500',
        'bytes 0-998/2500',
        'bytes 0-999/9999',
        'bytes 0-999',
        'bytes */2500',
        'bytes 0-99999999999999999999999999/2500',
        'nonsense',
      ]) {
        final server = await serve(
          (range) => partial(range, contentRange: contentRange),
        );

        await expectLater(
          download(server),
          rangeMismatch(start: 0, end: 999),
          reason: contentRange,
        );
      }
    });
  });
}
