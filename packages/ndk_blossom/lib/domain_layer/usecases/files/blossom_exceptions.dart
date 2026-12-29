/// Thrown when a blossom operation requires an identity that cannot sign, or
/// that the `AuthHandler` let no server see, so no request can carry an
/// authorization. Nothing is sent: going out bare is exactly what
/// [AuthPolicyRequire] rules out.
class BlossomAuthUnavailableException implements Exception {
  /// identity the operation required
  final String pubkey;

  /// blossom verb the authorization would have carried, such as "upload"
  final String operation;

  /// the required identity cannot sign or may not be revealed, so nothing was
  /// sent
  BlossomAuthUnavailableException(this.pubkey, this.operation);

  @override
  String toString() =>
      'BlossomAuthUnavailableException: $pubkey cannot sign or may not be '
      'revealed, so no blossom $operation request can be authorised';
}

/// Thrown when a download is larger than the `maxBytes` the caller allowed.
/// The request is cancelled, so the caller can offer to download the blob
/// anyway with a higher limit or none.
class BlossomBlobTooLargeException implements Exception {
  /// largest size the caller allowed, in bytes
  final int maxBytes;

  /// size the server announced, null when it announced none. It can be wrong,
  /// and even be below [maxBytes]
  final int? contentLength;

  /// the download was larger than [maxBytes]
  BlossomBlobTooLargeException({required this.maxBytes, this.contentLength});

  @override
  String toString() =>
      'BlossomBlobTooLargeException: the blob is larger than $maxBytes bytes, '
      'announced size: ${contentLength ?? 'unknown'}';
}

/// Thrown when the bytes a server sent do not hash to the sha256 asked for, so
/// they are not the blob: an error page, a truncated file, another blob.
class BlossomHashMismatchException implements Exception {
  /// server that sent the bytes, or the first of them if several did
  final String serverUrl;

  /// sha256 of the blob asked for
  final String expectedSha256;

  /// sha256 of the bytes received
  final String actualSha256;

  /// the bytes received are not the blob
  BlossomHashMismatchException({
    required this.serverUrl,
    required this.expectedSha256,
    required this.actualSha256,
  });

  @override
  String toString() =>
      'BlossomHashMismatchException: asked $serverUrl for blob '
      '$expectedSha256, got bytes with sha256 $actualSha256';
}

/// Thrown when a server answers a range request with something else than that
/// range, so the blob cannot be put back together.
class BlossomRangeMismatchException implements Exception {
  /// server that sent the answer
  final String serverUrl;

  /// first byte requested
  final int start;

  /// last byte requested, inclusive
  final int end;

  /// status code of the answer, 200 when the server ignored the range
  final int statusCode;

  /// `Content-Range` header of the answer, null when it had none
  final String? contentRange;

  /// size of the body received, in bytes
  final int receivedBytes;

  /// the answer is not the requested range
  BlossomRangeMismatchException({
    required this.serverUrl,
    required this.start,
    required this.end,
    required this.statusCode,
    required this.contentRange,
    required this.receivedBytes,
  });

  @override
  String toString() =>
      'BlossomRangeMismatchException: asked $serverUrl for bytes $start-$end, '
      'got HTTP $statusCode with $receivedBytes bytes, '
      'content-range: ${contentRange ?? 'none'}';
}
