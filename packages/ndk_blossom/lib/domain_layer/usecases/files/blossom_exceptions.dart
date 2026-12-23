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
