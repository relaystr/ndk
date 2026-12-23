import '../entities/blossom_strategies.dart';

import '../entities/blob_upload_progress.dart';
import '../entities/blossom_authorization.dart';
import '../entities/blossom_blobs.dart';
import '../entities/file_hash_progress.dart';

import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/tuple.dart';

abstract class BlossomRepository {
  /// Uploads a blob using the specified strategy
  /// Returns a stream of progress updates
  ///
  /// [dataStreamFactory] must be able to produce the body more than once: it
  /// is called once per server, and once more when a server asks the upload to
  /// authorise itself.
  Stream<BlobUploadProgress> uploadBlob({
    required Stream<List<int>> Function() dataStreamFactory,
    required int contentLength,
    required BlossomAuthorization authorization,
    String? contentType,
    required List<String> serverUrls,
    UploadStrategy strategy = UploadStrategy.mirrorAfterSuccess,
    bool mediaOptimisation = false,
  });

  /// Asks each server whether it would accept the upload, without sending the
  /// blob [BUD-06]. With [mediaOptimisation] it asks `/media` [BUD-05].
  Future<List<BlobUploadCheck>> checkUpload({
    required String sha256,
    required int contentLength,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
    String? contentType,
    bool mediaOptimisation = false,
  });

  /// Uploads a blob from a file path using the specified strategy
  /// Reads the file in chunks to minimize memory usage
  /// For web: prompts user to select a file via File System Access API
  /// For native: filePath is the actual file system path
  /// Returns a stream of progress updates
  Stream<BlobUploadProgress> uploadBlobFromFile({
    required String filePath,
    required BlossomAuthorization authorization,
    String? contentType,
    required List<String> serverUrls,
    UploadStrategy strategy = UploadStrategy.mirrorAfterSuccess,
    bool mediaOptimisation = false,
  });

  /// Gets a blob by trying servers sequentially until success
  /// With [BlossomAuthorization.none] the server must be public
  /// If [start] and [end] are null, the entire blob is returned
  /// [start] and [end] are used to download a range of bytes, @see MDN HTTP range requests
  ///
  /// [maxBytes] is the most to accept from each server, whatever size it
  /// announces. A server that goes over is given up on like one that fails. If
  /// no server succeeds and at least one went over, throws
  /// [BlossomBlobTooLargeException].
  ///
  /// A whole blob is checked against [sha256]. A server that sends other bytes
  /// is given up on like one that fails, and [BlossomHashMismatchException] is
  /// thrown if no other has the blob. A range cannot be checked.
  Future<BlobResponse> getBlob({
    required String sha256,
    required List<String> serverUrls,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
    int? start,
    int? end,
    int? maxBytes,
  });

  /// Downloads a blob directly to a file path
  /// For web: triggers browser download dialog with the file
  /// For native: saves to the file system at the given path
  ///
  /// When a server fails, the download goes on with the next one. If the bytes
  /// received do not hash to [sha256], it starts again without the server they
  /// came from.
  ///
  /// If no server succeeds, throws [BlossomBlobTooLargeException] if the blob is
  /// larger than [maxBytes], or [BlossomHashMismatchException] if a server sent
  /// other bytes, leaving no file behind.
  Future<void> downloadBlobToFile({
    required String sha256,
    required String outputPath,
    required List<String> serverUrls,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
    int? maxBytes,
  });

  /// Checks if the blob exists on the server
  /// With [BlossomAuthorization.none] the server must be public
  ///
  /// returns one server that has the blob
  Future<String> checkBlob({
    required String sha256,
    required List<String> serverUrls,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
  });

  /// Directly downloads a blob from the url, without blossom
  ///
  /// Throws [BlossomBlobTooLargeException] if it is larger than [maxBytes].
  Future<BlobResponse> directDownload({required Uri url, int? maxBytes});

  /// Directly downloads a blob from the url to a file, without blossom
  ///
  /// Throws [BlossomBlobTooLargeException] if it is larger than [maxBytes],
  /// leaving no file behind.
  Future<void> directDownloadToFile({
    required Uri url,
    required String outputPath,
    int? maxBytes,
  });

  /// checks if the server supports range requests, if no server supports range requests, the entire blob is returned
  /// otherwise, the blob is returned in chunks. @see MDN HTTP range requests
  ///
  /// If the blob is larger than [maxBytes], fails with
  /// [BlossomBlobTooLargeException], either before returning or as an error of
  /// the stream. The stream never emits more than [maxBytes].
  ///
  /// When a server fails, or answers with something else than the range it was
  /// asked for, the next one is asked for the same range. The stream only fails
  /// if none gives it, with [BlossomRangeMismatchException] if one answered with
  /// something else.
  ///
  /// The stream fails with [BlossomHashMismatchException], before the last
  /// chunk, if the bytes do not hash to [sha256]. Chunks already emitted must
  /// then be thrown away.
  Future<Stream<BlobResponse>> getBlobStream({
    required String sha256,
    required List<String> serverUrls,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
    int chunkSize = 1024 * 1024, // 1MB chunks
    int? maxBytes,
  });

  /// Checks if the server supports range requests and gets the content length \
  /// first value is whether the server supports range requests \
  /// second value is the content length of the blob in bytes
  Future<Tuple<bool, int?>> supportsRangeRequests({
    required String sha256,
    required String serverUrl,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
  });

  /// Lists blobs from the first successful server
  Future<List<BlobDescriptor>> listBlobs({
    required String pubkey,
    required List<String> serverUrls,
    DateTime? since,
    DateTime? until,
    BlossomAuthorization authorization = const BlossomAuthorization.none(),
  });

  /// Attempts to delete blob from all servers
  Future<List<BlobDeleteResult>> deleteBlob({
    required String sha256,
    required List<String> serverUrls,
    required BlossomAuthorization authorization,
  });

  /// Reports a blob to the server \
  /// [sha256] is the hash of the blob \
  /// [reportEvent] is the report event
  ///
  /// returns the http status code of the rcv server
  Future<int> report({
    required String sha256,
    required Nip01Event reportEvent,
    required String serverUrl,
  });

  /// Mirrors a blob from one server to another using the /mirror endpoint
  /// [fileUrl] is the source URL where the blob exists
  /// [serverUrl] is the target server to mirror to
  /// [sha256] is the hash of the blob
  /// [authorization] is the signed authorization event
  Future<BlobUploadResult> mirrorToServer({
    required String fileUrl,
    required String serverUrl,
    required String sha256,
    required BlossomAuthorization authorization,
  });

  /// Computes SHA256 hash of a file by reading it in chunks
  /// Returns stream updates with progress and a final event containing [FileHashProgress.hash]
  Stream<FileHashProgress> computeFileHash(String filePath);
}
