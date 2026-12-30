import 'dart:typed_data';

const _localNames = ['localhost', 'local', 'internal', 'lan', 'home.arpa'];

/// Whether [relayUrl], which is normalized, points to this device or into a
/// private network, as far as the url tells.
///
/// Numeric hosts that are not plainly written public addresses count as local,
/// as systems differ in how they read them. Names are not resolved, so a public
/// name for a private address is not recognized.
bool isLocalRelayUrl(String relayUrl) {
  final uri = Uri.tryParse(relayUrl);
  if (uri == null) return true;
  var host = uri.host.toLowerCase();
  if (host.contains(':')) return _isLocalIPv6(host);
  while (host.endsWith('.')) {
    host = host.substring(0, host.length - 1);
  }
  final labels = host.split('.');
  if (RegExp(r'^(\d+|0x[0-9a-f]*)$').hasMatch(labels.last)) {
    return _isLocalIPv4Text(labels);
  }
  return labels.length < 2 ||
      _localNames.any((name) => host == name || host.endsWith('.$name'));
}

bool _isLocalIPv4Text(List<String> labels) {
  final isPlain =
      labels.length == 4 &&
      labels.every((label) => RegExp(r'^(0|[1-9]\d{0,2})$').hasMatch(label));
  if (!isPlain) return true;
  final bytes = labels.map(int.parse).toList();
  return bytes.any((byte) => byte > 255) || _isLocalIPv4(bytes);
}

bool _isLocalIPv4(List<int> bytes) {
  final [a, b, c, _] = bytes;
  return a == 0 ||
      a == 10 ||
      a == 127 ||
      a == 100 && b >= 64 && b < 128 ||
      a == 169 && b == 254 ||
      a == 172 && b >= 16 && b < 32 ||
      a == 192 && b == 168 ||
      a == 192 && b == 0 && c == 0 ||
      a == 198 && (b == 18 || b == 19) ||
      a >= 224;
}

bool _isLocalIPv6(String host) {
  final Uint8List bytes;
  try {
    bytes = Uint8List.fromList(Uri.parseIPv6Address(host));
  } on FormatException {
    return true;
  }
  bool startsWith(List<int> prefix) =>
      Iterable<int>.generate(prefix.length)
          .every((index) => bytes[index] == prefix[index]);

  final embeddedIPv4 = switch (bytes) {
    _
        when startsWith(List.filled(12, 0)) ||
            startsWith([...List.filled(10, 0), 0xff, 0xff]) ||
            startsWith([0, 0x64, 0xff, 0x9b, ...List.filled(8, 0)]) =>
      bytes.sublist(12),
    _ when startsWith([0x20, 0x02]) => bytes.sublist(2, 6),
    _ => null,
  };
  if (embeddedIPv4 != null) return _isLocalIPv4(embeddedIPv4);
  return bytes[0] & 0xfe == 0xfc ||
      bytes[0] == 0xfe && bytes[1] & 0x80 == 0x80 ||
      bytes[0] == 0xff ||
      startsWith([0, 0x64, 0xff, 0x9b, 0, 1]);
}
