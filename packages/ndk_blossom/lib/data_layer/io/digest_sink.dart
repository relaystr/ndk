import 'package:crypto/crypto.dart';

/// Keeps the digest a chunked hash conversion ends with.
class DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}
