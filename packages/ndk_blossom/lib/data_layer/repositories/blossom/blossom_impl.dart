import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:http/http.dart' as http;
import 'package:rxdart/rxdart.dart';

import '../../../domain_layer/entities/blob_upload_progress.dart';
import '../../../domain_layer/entities/blossom_authorization.dart';
import '../../../domain_layer/entities/blossom_blobs.dart';
import '../../../domain_layer/entities/blossom_strategies.dart';
import '../../../domain_layer/entities/file_hash_progress.dart';

import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/tuple.dart';

import '../../../domain_layer/repositories/blossom.dart';
import '../../../domain_layer/usecases/files/blossom_exceptions.dart';

import 'package:ndk_core/data_layer/data_sources/http_request.dart';

import '../../io/digest_sink.dart';
import '../../io/file_io.dart';

import 'package:ndk_core/data_layer/models/nip_01_event_model.dart';
import 'package:ndk_core/shared/isolates/isolate_manager.dart';

const int _defaultChunkSize = 1024 * 1024;

bool _isSuccessStatus(int statusCode) => statusCode >= 200 && statusCode < 300;

String _authHeader(Nip01Event event) =>
    "Nostr ${Nip01EventModel.fromEntity(event).toBase64()}";

int? _statusCode(Object error) =>
    error is HttpRequestException ? error.statusCode : null;

/// the human readable explanation a server may give with an error [BUD-01]
String? _reason(Object error) =>
    error is HttpRequestException ? error.headers['x-reason'] : null;

BlossomBlobTooLargeException _tooLarge(HttpResponseTooLargeException error) =>
    BlossomBlobTooLargeException(
      maxBytes: error.maxBytes,
      contentLength: error.contentLength,
    );

BlobResponse _blobResponse(http.Response response) => BlobResponse(
  data: response.bodyBytes,
  mimeType: response.headers['content-type'],
  contentLength: int.tryParse(response.headers['content-length'] ?? ''),
  contentRange: response.headers['content-range'] ?? '',
);

/// What is left of the whole blob in [response] from byte [start] on, as if it
/// had been asked for as a range.
BlobResponse _restOfBlob(http.Response response, int start) {
  final blob = response.bodyBytes;
  final rest = Uint8List.sublistView(blob, min(start, blob.length));
  return BlobResponse(
    data: rest,
    mimeType: response.headers['content-type'],
    contentLength: rest.length,
    contentRange: 'bytes $start-${blob.length - 1}/${blob.length}',
  );
}

String _sha256Hex(Uint8List bytes) => crypto.sha256.convert(bytes).toString();

void _checkHash({
  required String serverUrl,
  required String expected,
  required String actual,
}) {
  if (actual == expected.toLowerCase()) return;
  throw BlossomHashMismatchException(
    serverUrl: serverUrl,
    expectedSha256: expected,
    actualSha256: actual,
  );
}

final _contentRangePattern = RegExp(
  r'^bytes (\d+)-(\d+)/(\d+|\*)$',
  caseSensitive: false,
);

/// Whether [response] holds bytes [start] to [end] of a blob of [size] bytes.
/// A missing `Content-Range` is accepted when the length is right: a browser
/// hides that header unless the server exposes it.
bool _isRequestedRange(
  http.Response response, {
  required int start,
  required int end,
  required int size,
}) {
  if (response.statusCode != 206) return false;
  if (response.bodyBytes.length != end - start + 1) return false;

  final contentRange = response.headers['content-range'];
  if (contentRange == null) return true;

  final match = _contentRangePattern.firstMatch(contentRange.trim());
  if (match == null) return false;
  final total = match.group(3);
  return int.tryParse(match.group(1) ?? '') == start &&
      int.tryParse(match.group(2) ?? '') == end &&
      (total == '*' || int.tryParse(total ?? '') == size);
}

/// A server that answers range requests, and the size of the blob it announced.
typedef _RangeSource = ({String serverUrl, int size});

/// What went wrong on each server a download has asked so far.
class _DownloadFailures {
  BlossomBlobTooLargeException? _tooLarge;
  BlossomHashMismatchException? _hashMismatch;
  BlossomRangeMismatchException? _rangeMismatch;
  Object? _last;

  void add(Object failure) {
    switch (failure) {
      case BlossomBlobTooLargeException():
        _tooLarge ??= failure;
      case BlossomHashMismatchException():
        _hashMismatch ??= failure;
      case BlossomRangeMismatchException():
        _rangeMismatch ??= failure;
      default:
        _last = failure;
    }
  }

  Exception get mostTelling =>
      _tooLarge ??
      _hashMismatch ??
      _rangeMismatch ??
      Exception(
        'Failed to get blob from any of the servers. Last error: $_last',
      );
}

BlobUploadResult _uploadFailure(String serverUrl, Object error) =>
    BlobUploadResult(
      serverUrl: serverUrl,
      success: false,
      error: error.toString(),
      statusCode: _statusCode(error),
      reason: _reason(error),
    );

/// Whether a server refused for want of an identity, which is an invitation to
/// try again with one. BUD-01 says 401 and some servers say 403, but a 403 on
/// a request that already carried an authorization refuses that identity
/// rather than asking for one, so replaying it would change nothing.
bool _isAuthRefusal(Object error, {required bool sentAuth}) =>
    error is HttpRequestException &&
    (error.statusCode == 401 || (!sentAuth && error.statusCode == 403));

/// What to send [serverUrl] before it refuses: the upfront event, or the one
/// an earlier refusal from that same server already signed.
Nip01Event? _initial(BlossomAuthorization authorization, String serverUrl) =>
    authorization.upfront ?? authorization.resolvedFor(serverUrl);

/// Sends, and sends once more with a freshly signed event if the server
/// answered by asking for one.
Future<T> _withAuthRetry<T>(
  BlossomAuthorization authorization,
  String serverUrl,
  Future<T> Function(Nip01Event? authEvent) send,
) async {
  final initial = _initial(authorization, serverUrl);
  try {
    return await send(initial);
  } catch (e) {
    if (!_isAuthRefusal(e, sentAuth: initial != null)) rethrow;
    final signed = await authorization.onRefusal(serverUrl);
    if (signed == null) rethrow;
    return await send(signed);
  }
}

class BlossomRepositoryImpl implements BlossomRepository {
  final HttpRequestDS client;
  final FileIO fileIO;

  BlossomRepositoryImpl({required this.client, required this.fileIO});

  @override
  Stream<BlobUploadProgress> uploadBlob({
    required Stream<List<int>> Function() dataStreamFactory,
    required int contentLength,
    required BlossomAuthorization authorization,
    String? contentType,
    required List<String> serverUrls,
    UploadStrategy strategy = UploadStrategy.mirrorAfterSuccess,
    bool mediaOptimisation = false,
  }) async* {
    switch (strategy) {
      case UploadStrategy.mirrorAfterSuccess:
        yield* _uploadWithMirroring(
          dataStreamFactory: dataStreamFactory,
          contentLength: contentLength,
          serverUrls: serverUrls,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        );
      case UploadStrategy.allSimultaneous:
        yield* _uploadToAllServers(
          dataStreamFactory: dataStreamFactory,
          contentLength: contentLength,
          serverUrls: serverUrls,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        );
      case UploadStrategy.firstSuccess:
        yield* _uploadToFirstSuccess(
          dataStreamFactory: dataStreamFactory,
          contentLength: contentLength,
          serverUrls: serverUrls,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        );
    }
  }

  @override
  Stream<BlobUploadProgress> uploadBlobFromFile({
    required String filePath,
    required BlossomAuthorization authorization,
    String? contentType,
    required List<String> serverUrls,
    UploadStrategy strategy = UploadStrategy.mirrorAfterSuccess,
    bool mediaOptimisation = false,
  }) async* {
    // Get file size without reading the file content
    final totalSize = await fileIO.getFileSize(filePath);

    // Create factory that reads file each time from disk
    Stream<List<int>> streamFactory() =>
        fileIO.readFileAsStream(filePath, chunkSize: 1024 * 1024);

    switch (strategy) {
      case UploadStrategy.mirrorAfterSuccess:
        yield* _uploadWithMirroring(
          dataStreamFactory: streamFactory,
          contentLength: totalSize,
          serverUrls: serverUrls,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        );
      case UploadStrategy.allSimultaneous:
        yield* _uploadToAllServers(
          dataStreamFactory: streamFactory,
          contentLength: totalSize,
          serverUrls: serverUrls,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        );
      case UploadStrategy.firstSuccess:
        yield* _uploadToFirstSuccess(
          dataStreamFactory: streamFactory,
          contentLength: totalSize,
          serverUrls: serverUrls,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        );
    }
  }

  Stream<BlobUploadProgress> _uploadWithMirroring({
    required Stream<List<int>> Function() dataStreamFactory,
    required int contentLength,
    required BlossomAuthorization authorization,
    required List<String> serverUrls,
    String? contentType,
    bool mediaOptimisation = false,
  }) async* {
    final results = <BlobUploadResult>[];
    BlobUploadResult? successfulUpload;

    // Try servers until we get a successful upload
    for (final serverUrl in serverUrls) {
      try {
        await for (final progress in _uploadToServer(
          serverUrl: serverUrl,
          dataStreamFactory: dataStreamFactory,
          contentLength: contentLength,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        )) {
          yield BlobUploadProgress(
            currentServer: serverUrl,
            sentBytes: progress.sentBytes,
            totalBytes: progress.totalBytes,
            completedUploads: results,
            phase: UploadPhase.uploading,
            progressPhase: progress.progress,
          );

          if (progress.isComplete && progress.response != null) {
            final result = BlobUploadResult(
              serverUrl: serverUrl,
              success: true,
              descriptor: BlobDescriptor.fromJson(
                jsonDecode(progress.response!.body),
              ),
              statusCode: progress.response!.statusCode,
            );
            results.add(result);
            successfulUpload = result;
            break;
          } else if (progress.isComplete && progress.error != null) {
            results.add(_uploadFailure(serverUrl, progress.error!));
          }
        }
      } catch (e) {
        // Handle network exceptions (e.g., host lookup failures)
        results.add(_uploadFailure(serverUrl, e));
      }

      if (successfulUpload != null) break;
    }

    // If we found a working server, mirror to all other servers that haven't been tried yet
    if (successfulUpload != null) {
      final successIndex = serverUrls.indexOf(successfulUpload.serverUrl);
      final remainingServers = serverUrls.sublist(successIndex + 1);

      if (remainingServers.isNotEmpty) {
        var mirrorsCompleted = 0;
        final mirrorsTotal = remainingServers.length;

        yield BlobUploadProgress(
          currentServer: successfulUpload.serverUrl,
          sentBytes: contentLength,
          totalBytes: contentLength,
          completedUploads: List.from(results),
          phase: UploadPhase.mirroring,
          progressPhase: 0,
          mirrorsTotal: mirrorsTotal,
          mirrorsCompleted: mirrorsCompleted,
        );

        for (final url in remainingServers) {
          final mirrorResult = await mirrorToServer(
            fileUrl: successfulUpload.descriptor!.url,
            serverUrl: url,
            sha256: successfulUpload.descriptor!.sha256,
            authorization: authorization,
          );
          results.add(mirrorResult);
          mirrorsCompleted++;

          yield BlobUploadProgress(
            currentServer: url,
            sentBytes: contentLength,
            totalBytes: contentLength,
            completedUploads: List.from(results),
            phase: UploadPhase.mirroring,
            progressPhase: mirrorsTotal > 0
                ? mirrorsCompleted / mirrorsTotal
                : 1,
            mirrorsTotal: mirrorsTotal,
            mirrorsCompleted: mirrorsCompleted,
          );
        }
      }
    }

    // Emit final progress
    yield BlobUploadProgress(
      currentServer: '',
      sentBytes: successfulUpload != null ? contentLength : 0,
      totalBytes: contentLength,
      completedUploads: results,
      phase: UploadPhase.mirroring,
      progressPhase: 1,
      isComplete: true,
    );
  }

  Stream<BlobUploadProgress> _uploadToAllServers({
    required Stream<List<int>> Function() dataStreamFactory,
    required int contentLength,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    String? contentType,
    bool mediaOptimisation = false,
  }) async* {
    final results = <BlobUploadResult>[];
    final progressSubject = BehaviorSubject<BlobUploadProgress>.seeded(
      BlobUploadProgress(
        currentServer: '',
        sentBytes: 0,
        totalBytes: contentLength,
        completedUploads: [],
        phase: UploadPhase.uploading,
        progressPhase: 0,
      ),
    );

    // Start all uploads simultaneously
    final uploadFutures = serverUrls.map((serverUrl) async {
      try {
        await for (final progress in _uploadToServer(
          serverUrl: serverUrl,
          dataStreamFactory: dataStreamFactory,
          contentLength: contentLength,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        )) {
          // Emit intermediate per-server progress updates
          if (!progress.isComplete) {
            progressSubject.add(
              BlobUploadProgress(
                currentServer: serverUrl,
                sentBytes: progress.sentBytes,
                totalBytes: progress.totalBytes,
                completedUploads: List.from(results),
                phase: UploadPhase.uploading,
                progressPhase: progress.progress,
              ),
            );
            continue;
          }
          if (progress.isComplete && progress.response != null) {
            final result = BlobUploadResult(
              serverUrl: serverUrl,
              success: true,
              descriptor: BlobDescriptor.fromJson(
                jsonDecode(progress.response!.body),
              ),
              statusCode: progress.response!.statusCode,
            );
            results.add(result);
            progressSubject.add(
              BlobUploadProgress(
                currentServer: serverUrl,
                sentBytes: progress.sentBytes,
                totalBytes: contentLength,
                completedUploads: List.from(results),
                phase: UploadPhase.uploading,
                progressPhase: progress.progress,
              ),
            );
          } else if (progress.isComplete && progress.error != null) {
            results.add(_uploadFailure(serverUrl, progress.error!));
            progressSubject.add(
              BlobUploadProgress(
                currentServer: serverUrl,
                sentBytes: progress.sentBytes,
                totalBytes: contentLength,
                completedUploads: List.from(results),
                phase: UploadPhase.uploading,
                progressPhase: progress.progress,
              ),
            );
          }
        }
      } catch (e) {
        // Handle network exceptions (e.g., host lookup failures)
        results.add(_uploadFailure(serverUrl, e));
        progressSubject.add(
          BlobUploadProgress(
            currentServer: serverUrl,
            sentBytes: 0,
            totalBytes: contentLength,
            completedUploads: List.from(results),
            phase: UploadPhase.uploading,
            progressPhase: 0,
          ),
        );
      }
    }).toList();

    // When all uploads complete, close the stream
    Future.wait(uploadFutures).then((_) async {
      progressSubject.add(
        BlobUploadProgress(
          currentServer: '',
          sentBytes: contentLength,
          totalBytes: contentLength,
          completedUploads: List.from(results),
          phase: UploadPhase.mirroring,
          progressPhase: 1,
          isComplete: true,
        ),
      );
      await progressSubject.close();
    });

    // Forward progress updates until the subject closes
    yield* progressSubject.stream;
  }

  Stream<BlobUploadProgress> _uploadToFirstSuccess({
    required Stream<List<int>> Function() dataStreamFactory,
    required int contentLength,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    String? contentType,
    bool mediaOptimisation = false,
  }) async* {
    final results = <BlobUploadResult>[];

    for (final url in serverUrls) {
      try {
        await for (final progress in _uploadToServer(
          serverUrl: url,
          dataStreamFactory: dataStreamFactory,
          contentLength: contentLength,
          contentType: contentType,
          authorization: authorization,
          mediaOptimisation: mediaOptimisation,
        )) {
          yield BlobUploadProgress(
            currentServer: url,
            sentBytes: progress.sentBytes,
            totalBytes: progress.totalBytes,
            completedUploads: results,
            phase: UploadPhase.uploading,
            progressPhase: progress.progress,
          );

          if (progress.isComplete && progress.response != null) {
            final result = BlobUploadResult(
              serverUrl: url,
              success: true,
              descriptor: BlobDescriptor.fromJson(
                jsonDecode(progress.response!.body),
              ),
              statusCode: progress.response!.statusCode,
            );
            results.add(result);

            yield BlobUploadProgress(
              currentServer: url,
              sentBytes: progress.sentBytes,
              totalBytes: contentLength,
              completedUploads: results,
              phase: UploadPhase.mirroring,
              progressPhase: 1,
              isComplete: true,
            );
            return;
          } else if (progress.isComplete && progress.error != null) {
            results.add(_uploadFailure(url, progress.error!));
          }
        }
      } catch (e) {
        // Handle network exceptions (e.g., host lookup failures)
        results.add(_uploadFailure(url, e));
      }
    }

    // All servers failed
    yield BlobUploadProgress(
      currentServer: '',
      sentBytes: 0,
      totalBytes: contentLength,
      completedUploads: results,
      phase: UploadPhase.mirroring,
      progressPhase: 1,
      isComplete: true,
    );
  }

  /// Upload a file to a server \
  /// If [mediaOptimisation] is true, the server will optimise the file for media streaming using the /media endpoint [BUD-05]
  Stream<UploadProgress> _uploadToServer({
    required String serverUrl,
    required Stream<List<int>> Function() dataStreamFactory,
    required int contentLength,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
    String? contentType,
    bool mediaOptimisation = false,
  }) async* {
    final endpointUrl = mediaOptimisation
        ? '$serverUrl/media'
        : '$serverUrl/upload';

    Map<String, String> headersFor(Nip01Event? authEvent) => {
      'Content-Type': ?contentType,
      if (authEvent != null) 'Authorization': _authHeader(authEvent),
      'Content-Length': '$contentLength',
    };

    Stream<UploadProgress> send(Nip01Event? authEvent) => client.putStream(
      url: Uri.parse(endpointUrl),
      body: dataStreamFactory(),
      headers: headersFor(authEvent),
      contentLength: contentLength,
    );

    final initial = _initial(authorization, serverUrl);
    try {
      // consumed rather than delegated with yield*, which would forward the
      // refusal straight to the caller instead of raising it here
      await for (final progress in send(initial)) {
        yield progress;
      }
      return;
    } catch (e) {
      if (!_isAuthRefusal(e, sentAuth: initial != null)) rethrow;
      final signed = await authorization.onRefusal(serverUrl);
      if (signed == null) rethrow;
      // the body is read from scratch, so progress starts over
      yield* send(signed);
    }
  }

  @override
  Future<List<BlobUploadCheck>> checkUpload({
    required String sha256,
    required int contentLength,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    String? contentType,
    bool mediaOptimisation = false,
  }) => Future.wait(
    serverUrls.map(
      (serverUrl) => _checkUploadOnServer(
        serverUrl: serverUrl,
        sha256: sha256,
        contentLength: contentLength,
        authorization: authorization,
        contentType: contentType,
        mediaOptimisation: mediaOptimisation,
      ),
    ),
  );

  Future<BlobUploadCheck> _checkUploadOnServer({
    required String serverUrl,
    required String sha256,
    required int contentLength,
    required BlossomAuthorization authorization,
    String? contentType,
    bool mediaOptimisation = false,
  }) async {
    final endpoint = mediaOptimisation ? 'media' : 'upload';
    try {
      final response = await _withAuthRetry(
        authorization,
        serverUrl,
        (authEvent) => client.head(
          url: Uri.parse('$serverUrl/$endpoint'),
          headers: {
            'X-SHA-256': sha256,
            'X-Content-Length': '$contentLength',
            'X-Content-Type': ?contentType,
            if (authEvent != null) 'Authorization': _authHeader(authEvent),
          },
        ),
      );
      return BlobUploadCheck(
        serverUrl: serverUrl,
        statusCode: response.statusCode,
      );
    } catch (e) {
      return BlobUploadCheck(
        serverUrl: serverUrl,
        statusCode: _statusCode(e),
        reason: _reason(e),
        error: e.toString(),
      );
    }
  }

  /// Mirror a file from one server to another, based on the file URL
  @override
  Future<BlobUploadResult> mirrorToServer({
    required String fileUrl,
    required String serverUrl,
    required String sha256,
    required BlossomAuthorization authorization,
  }) async {
    final jsonMsg = {"url": fileUrl};

    final String myBody = jsonEncode(jsonMsg);
    try {
      // Mirror endpoint is PUT /mirror/
      final response = await _withAuthRetry(
        authorization,
        serverUrl,
        (authEvent) => client.put(
          url: Uri.parse('$serverUrl/mirror'),
          body: myBody,
          headers: {
            if (authEvent != null) 'Authorization': _authHeader(authEvent),
            'Content-Type': 'application/json',
          },
        ),
      );

      if (!_isSuccessStatus(response.statusCode)) {
        return BlobUploadResult(
          serverUrl: serverUrl,
          success: false,
          error: 'HTTP ${response.statusCode}, ${response.body}',
        );
      }

      return BlobUploadResult(
        serverUrl: serverUrl,
        success: true,
        descriptor: BlobDescriptor.fromJson(jsonDecode(response.body)),
        statusCode: response.statusCode,
      );
    } catch (e) {
      return _uploadFailure(serverUrl, e);
    }
  }

  @override
  Future<BlobResponse> getBlob({
    required String sha256,
    required List<String> serverUrls,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
    int? start,
    int? end,
    int? maxBytes,
  }) async => _blobResponse(
    await _fetchBlob(
      sha256: sha256,
      serverUrls: serverUrls,
      authorization: authorization,
      start: start,
      end: end,
      maxBytes: maxBytes,
      failures: _DownloadFailures(),
    ),
  );

  Future<http.Response> _fetchBlob({
    required String sha256,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    required _DownloadFailures failures,
    int? start,
    int? end,
    int? maxBytes,
  }) async {
    for (final url in serverUrls) {
      try {
        return await _fetchBlobFrom(
          serverUrl: url,
          sha256: sha256,
          authorization: authorization,
          start: start,
          end: end,
          maxBytes: maxBytes,
        );
      } catch (e) {
        failures.add(e);
      }
    }
    throw failures.mostTelling;
  }

  /// Any answer that is not a requested range is taken as the whole blob, and
  /// returned only if it hashes to [sha256].
  Future<http.Response> _fetchBlobFrom({
    required String serverUrl,
    required String sha256,
    required BlossomAuthorization authorization,
    int? start,
    int? end,
    int? maxBytes,
  }) async {
    Map<String, String> headersFor(Nip01Event? authEvent) => {
      // Create range header in format "bytes=start-end"
      // If end is null, it means "until the end of the file"
      if (start != null) 'range': 'bytes=$start-${end ?? ''}',
      if (authEvent != null) 'Authorization': _authHeader(authEvent),
    };

    final http.Response response;
    try {
      response = await _withAuthRetry(
        authorization,
        serverUrl,
        (authEvent) => client.get(
          url: Uri.parse('$serverUrl/$sha256'),
          headers: headersFor(authEvent),
          maxBytes: maxBytes,
        ),
      );
    } on HttpResponseTooLargeException catch (e) {
      throw _tooLarge(e);
    }

    // Check for both 200 (full content) and 206 (partial content) status codes
    if (response.statusCode != 200 && response.statusCode != 206) {
      throw Exception('HTTP ${response.statusCode}');
    }

    final isRange = start != null && response.statusCode == 206;
    if (!isRange) {
      _checkHash(
        serverUrl: serverUrl,
        expected: sha256,
        actual: await IsolateManager.instance.runInComputeIsolate(
          _sha256Hex,
          response.bodyBytes,
        ),
      );
    }
    return response;
  }

  @override
  Future<String> checkBlob({
    required String sha256,
    required List<String> serverUrls,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
  }) async {
    Exception? lastError;

    for (final url in serverUrls) {
      try {
        final response = await _withAuthRetry(
          authorization,
          url,
          (authEvent) => client.head(
            url: Uri.parse('$url/$sha256'),
            headers: <String, String>{
              if (authEvent != null) 'Authorization': _authHeader(authEvent),
            },
          ),
        );

        if (_isSuccessStatus(response.statusCode)) {
          return '$url/$sha256';
        }
        lastError = Exception('HTTP ${response.statusCode}');
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
      }
    }

    throw Exception(
      'Failed to check blob from any of the servers. Last error: $lastError',
    );
  }

  /// first value is whether the server supports range requests \
  /// second value is the content length of the blob in bytes
  @override
  Future<Tuple<bool, int?>> supportsRangeRequests({
    required String sha256,
    required String serverUrl,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
  }) async {
    try {
      final response = await _withAuthRetry(
        authorization,
        serverUrl,
        (authEvent) => client.head(
          url: Uri.parse('$serverUrl/$sha256'),
          headers: <String, String>{
            if (authEvent != null) 'Authorization': _authHeader(authEvent),
          },
        ),
      );

      final acceptRanges = response.headers['accept-ranges'];
      final contentLength = int.tryParse(
        response.headers['content-length'] ?? '',
      );
      return Tuple(acceptRanges?.toLowerCase() == 'bytes', contentLength);
    } catch (e) {
      return Tuple(false, null);
    }
  }

  @override
  Future<Stream<BlobResponse>> getBlobStream({
    required String sha256,
    required List<String> serverUrls,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
    int chunkSize = _defaultChunkSize,
    int? maxBytes,
  }) => _openBlobStream(
    sha256: sha256,
    serverUrls: serverUrls,
    authorization: authorization,
    chunkSize: chunkSize,
    maxBytes: maxBytes,
    failures: _DownloadFailures(),
  );

  Future<Stream<BlobResponse>> _openBlobStream({
    required String sha256,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    required int chunkSize,
    required int? maxBytes,
    required _DownloadFailures failures,
  }) async {
    final source = await _findRangeSource(
      sha256: sha256,
      serverUrls: serverUrls,
      authorization: authorization,
      maxBytes: maxBytes,
    );

    if (source == null) {
      // Fallback to regular download if no server supports range requests
      final response = await _fetchBlob(
        sha256: sha256,
        serverUrls: serverUrls,
        authorization: authorization,
        maxBytes: maxBytes,
        failures: failures,
      );
      return Stream.value(_blobResponse(response));
    }

    return _chunkedBlobStream(
      sha256: sha256,
      source: source,
      serverUrls: serverUrls,
      authorization: authorization,
      chunkSize: chunkSize,
      maxBytes: maxBytes,
      failures: failures,
    );
  }

  Future<_RangeSource?> _findRangeSource({
    required String sha256,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    required int? maxBytes,
  }) async {
    for (final url in serverUrls) {
      final support = await supportsRangeRequests(
        sha256: sha256,
        serverUrl: url,
        authorization: authorization,
      );
      final size = support.second;
      if (!support.first || size == null || size < 1) continue;
      if (maxBytes == null || size <= maxBytes) {
        return (serverUrl: url, size: size);
      }
    }
    return null;
  }

  /// Fetches one range at a time, as the caller reads, so a large blob is
  /// never held whole in memory. When a server fails, the next one is asked for
  /// the same range. A server may ignore the range and answer 200 with the
  /// whole blob [RFC 9110, section 14.2]: what is missing is taken from it.
  ///
  /// The size [source] announced is only trusted once its first range is
  /// emitted. Until then a failure starts over with the other servers.
  ///
  /// The hash is checked before the last chunk is emitted, so a caller never
  /// receives the whole of a wrong blob.
  Stream<BlobResponse> _chunkedBlobStream({
    required String sha256,
    required _RangeSource source,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    required int chunkSize,
    required int? maxBytes,
    required _DownloadFailures failures,
  }) async* {
    final (serverUrl: sourceUrl, :size) = source;
    final sourceIndex = serverUrls.indexOf(sourceUrl);
    final otherUrls = [
      ...serverUrls.skip(sourceIndex + 1),
      ...serverUrls.take(sourceIndex),
    ];

    final digestSink = DigestSink();
    final hasher = crypto.sha256.startChunkedConversion(digestSink);
    var candidates = [sourceUrl];
    int offset = 0;

    while (offset < size) {
      final end = (offset + chunkSize - 1).clamp(0, size - 1);
      final answer = await _fetchRange(
        sha256: sha256,
        serverUrls: candidates,
        authorization: authorization,
        start: offset,
        end: end,
        size: size,
        maxBytes: maxBytes,
        failures: failures,
      );
      if (answer == null) break;

      final (:serverUrl, :response) = answer;
      final isWholeBlob = response.statusCode == 200;
      if (isWholeBlob && offset == 0) {
        yield _blobResponse(response);
        return;
      }

      final chunk = isWholeBlob
          ? _restOfBlob(response, offset)
          : _blobResponse(response);
      hasher.add(chunk.data);

      final isLast = isWholeBlob || end == size - 1;
      if (isLast) {
        hasher.close();
        try {
          _checkHash(
            serverUrl: sourceUrl,
            expected: sha256,
            actual: digestSink.value.toString(),
          );
        } on BlossomHashMismatchException catch (e) {
          failures.add(e);
          if (offset > 0) rethrow;
          break;
        }
      }

      yield chunk;
      if (isLast) return;

      if (offset == 0) candidates = [sourceUrl, ...otherUrls];
      final answeredIndex = candidates.indexOf(serverUrl);
      candidates = [
        ...candidates.skip(answeredIndex),
        ...candidates.take(answeredIndex),
      ];
      offset = end + 1;
    }

    if (offset > 0) throw failures.mostTelling;

    yield* await _openBlobStream(
      sha256: sha256,
      serverUrls: otherUrls,
      authorization: authorization,
      chunkSize: chunkSize,
      maxBytes: maxBytes,
      failures: failures,
    );
  }

  /// The first answer that is either the range or the whole blob, null when no
  /// server gives one.
  Future<({String serverUrl, http.Response response})?> _fetchRange({
    required String sha256,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    required int start,
    required int end,
    required int size,
    required int? maxBytes,
    required _DownloadFailures failures,
  }) async {
    for (final url in serverUrls) {
      try {
        final response = await _fetchBlobFrom(
          serverUrl: url,
          sha256: sha256,
          authorization: authorization,
          start: start,
          end: end,
          maxBytes: maxBytes,
        );
        if (response.statusCode == 200 ||
            _isRequestedRange(response, start: start, end: end, size: size)) {
          return (serverUrl: url, response: response);
        }
        failures.add(
          BlossomRangeMismatchException(
            serverUrl: url,
            start: start,
            end: end,
            statusCode: response.statusCode,
            contentRange: response.headers['content-range'],
            receivedBytes: response.bodyBytes.length,
          ),
        );
      } on BlossomBlobTooLargeException catch (e) {
        failures.add(
          BlossomBlobTooLargeException(
            maxBytes: e.maxBytes,
            contentLength: size,
          ),
        );
      } catch (e) {
        failures.add(e);
      }
    }
    return null;
  }

  @override
  Future<List<BlobDescriptor>> listBlobs({
    required pubkey,
    required List<String> serverUrls,
    DateTime? since,
    DateTime? until,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
  }) async {
    Exception? lastError;

    for (final url in serverUrls) {
      try {
        final queryParams = <String, String>{
          if (since != null) 'since': '${since.millisecondsSinceEpoch ~/ 1000}',
          if (until != null) 'until': '${until.millisecondsSinceEpoch ~/ 1000}',
        };

        final response = await _withAuthRetry(
          authorization,
          url,
          (authEvent) => client.get(
            url: Uri.parse('$url/list/$pubkey')
                .replace(queryParameters: queryParams),
            headers: <String, String>{
              if (authEvent != null) 'Authorization': _authHeader(authEvent),
            },
          ),
        );

        if (response.statusCode == 200) {
          final List<dynamic> json = jsonDecode(response.body);
          return json.map((j) => BlobDescriptor.fromJson(j)).toList();
        }
        lastError = Exception('HTTP ${response.statusCode}');
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
      }
    }

    throw Exception(
      'Failed to list blobs from all servers. Last error: $lastError',
    );
  }

  @override
  Future<List<BlobDeleteResult>> deleteBlob({
    required String sha256,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
  }) async {
    final results = await Future.wait(
      serverUrls.map(
        (url) => _deleteFromServer(
          serverUrl: url,
          sha256: sha256,
          authorization: authorization,
        ),
      ),
    );
    return results;
  }

  Future<BlobDeleteResult> _deleteFromServer({
    required String serverUrl,
    required String sha256,
    required BlossomAuthorization authorization,
  }) async {
    try {
      final response = await _withAuthRetry(
        authorization,
        serverUrl,
        (authEvent) => client.delete(
          url: Uri.parse('$serverUrl/$sha256'),
          headers: {
            if (authEvent != null) 'Authorization': _authHeader(authEvent),
          },
        ),
      );

      return BlobDeleteResult(
        serverUrl: serverUrl,
        success: _isSuccessStatus(response.statusCode),
        error: !_isSuccessStatus(response.statusCode)
            ? 'HTTP ${response.statusCode}'
            : null,
      );
    } catch (e) {
      return BlobDeleteResult(
        serverUrl: serverUrl,
        success: false,
        error: e.toString(),
      );
    }
  }

  @override
  Future<BlobResponse> directDownload({required Uri url, int? maxBytes}) async {
    try {
      final response = await client.get(url: url, maxBytes: maxBytes);
      return _blobResponse(response);
    } on HttpResponseTooLargeException catch (e) {
      throw _tooLarge(e);
    }
  }

  @override
  Future<void> directDownloadToFile({
    required Uri url,
    required String outputPath,
    int? maxBytes,
  }) async {
    final response = client.getStream(url: url, maxBytes: maxBytes);
    try {
      await fileIO.writeFileStream(
        outputPath,
        response.map((chunk) => Uint8List.fromList(chunk)),
      );
    } on HttpResponseTooLargeException catch (e) {
      throw _tooLarge(e);
    }
  }

  @override
  Future<void> downloadBlobToFile({
    required String sha256,
    required String outputPath,
    required List<String> serverUrls,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
    int? maxBytes,
  }) async {
    final failures = _DownloadFailures();
    final candidates = [...serverUrls];

    while (true) {
      var hasStarted = false;
      try {
        // Use the streaming method to download and write to file
        final stream = await _openBlobStream(
          sha256: sha256,
          serverUrls: candidates,
          authorization: authorization,
          chunkSize: _defaultChunkSize,
          maxBytes: maxBytes,
          failures: failures,
        );
        await fileIO.writeFileStream(
          outputPath,
          stream.map((response) {
            hasStarted = true;
            return response.data;
          }),
        );
        return;
      } on BlossomHashMismatchException catch (e) {
        // before the first chunk, every server has already been tried
        if (!hasStarted || !candidates.remove(e.serverUrl)) rethrow;
      }
    }
  }

  @override
  Future<int> report({
    required String serverUrl,
    required String sha256,
    required Nip01Event reportEvent,
  }) async {
    final String myBody = jsonEncode(
      Nip01EventModel.fromEntity(reportEvent).toJson(),
    );

    final response = await client.put(
      url: Uri.parse('$serverUrl/report'),
      body: myBody, //reportEvent.toBase64(),
      headers: {'Content-Type': 'application/json'},
    );
    return response.statusCode;
  }

  @override
  Stream<FileHashProgress> computeFileHash(String filePath) {
    return fileIO.computeFileHash(filePath);
  }
}
