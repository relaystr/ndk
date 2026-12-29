import 'package:ndk_core/shared/helpers/relay_helper.dart';

/// Longest relay URL accepted as a hint.
const int kMaxRelayHintLength = 512;

/// Returns [url] normalized for use as a relay hint in a public event, or null
/// when it must not be published.
///
/// A URL with a query or a fragment is rejected because either can carry an
/// access token. It is not shortened, since the result may name another
/// endpoint. Secrets in the path cannot be detected.
String? publicRelayHint(String? url) {
  if (url == null || url.length > kMaxRelayHintLength) return null;

  final cleaned = cleanRelayUrl(url);
  if (cleaned == null || cleaned.contains('?') || cleaned.contains('#')) {
    return null;
  }
  return cleaned;
}
