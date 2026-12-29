import 'package:ndk/shared/helpers/relay_hint.dart';
import 'package:test/test.dart';

void main() {
  group('publicRelayHint', () {
    final accepted = {
      "wss://relay.example.com": "wss://relay.example.com",
      "WSS://Relay.Example.com:443/": "wss://relay.example.com",
      "wss://relay.example.com/v1": "wss://relay.example.com/v1",
      "wss://user:password@relay.example.com": "wss://relay.example.com",
    };
    for (final entry in accepted.entries) {
      test('normalizes ${entry.key}', () {
        expect(publicRelayHint(entry.key), entry.value);
      });
    }

    for (final url in [
      null,
      "",
      "not a relay",
      "https://relay.example.com",
      "wss://relay.example.com?token=SECRET",
      "wss://relay.example.com/?token=SECRET",
      "wss://relay.example.com/v1?token=SECRET",
      "wss://relay.example.com/v1#SECRET",
    ]) {
      test('rejects $url', () {
        expect(publicRelayHint(url), isNull);
      });
    }

    test('rejects a URL over the length limit', () {
      const base = "wss://relay.example.com/";
      final longest = base + "x" * (kMaxRelayHintLength - base.length);

      expect(publicRelayHint(longest), longest);
      expect(publicRelayHint("${longest}x"), isNull);
    });
  });
}
