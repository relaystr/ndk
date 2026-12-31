import 'package:ndk/domain_layer/usecases/gossip/local_relay.dart';
import 'package:ndk_core/shared/helpers/relay_helper.dart';
import 'package:test/test.dart';

void main() {
  for (final host in [
    'localhost',
    'LOCALHOST',
    'localhost.',
    'relay.localhost',
    'umbrel.local',
    'relay.lan',
    'db.internal',
    'nas.home.arpa',
    'router',
    '0.0.0.0',
    '10.0.2.2',
    '127.0.0.1',
    '127.255.0.9',
    '100.64.0.1',
    '169.254.169.254',
    '172.16.0.1',
    '172.31.255.255',
    '192.168.1.10',
    '198.18.0.1',
    '224.0.0.1',
    '255.255.255.255',
    '127.1',
    '2130706433',
    '0x7f000001',
    '0x7f.0.0.1',
    '0177.0.0.1',
    '127.0.0.1.',
    '999.1.1.1',
    '[::]',
    '[::1]',
    '[fc00::1]',
    '[fd12:3456::1]',
    '[fe80::1]',
    '[fec0::1]',
    '[ff02::1]',
    '[::ffff:127.0.0.1]',
    '[::ffff:c0a8:010a]',
    '[::127.0.0.1]',
    '[64:ff9b::10.0.0.1]',
    '[64:ff9b:1::1]',
    '[2002:7f00:1::]',
  ]) {
    test('$host is local', () {
      final url = 'ws://$host:7777';
      expect(isLocalRelayUrl(url), isTrue);
      final cleaned = cleanRelayUrl(url);
      if (cleaned != null) expect(isLocalRelayUrl(cleaned), isTrue);
    });
  }

  for (final host in [
    'relay.example.com',
    'localhost.example.com',
    'local.example.com',
    'mylan.net',
    '10.example.com',
    'abcdefghijklmnop.onion',
    '1.1.1.1',
    '11.0.0.1',
    '100.128.0.1',
    '172.32.0.1',
    '192.0.2.1',
    '192.169.0.1',
    '223.255.255.255',
    '[2606:4700::1111]',
    '[::ffff:1.1.1.1]',
    '[64:ff9b::1.1.1.1]',
    '[2002:0101:0101::]',
  ]) {
    test('$host is not local', () {
      expect(isLocalRelayUrl('wss://$host/path'), isFalse);
    });
  }

  test('what cannot be read counts as local', () {
    expect(isLocalRelayUrl('wss://[broken'), isTrue);
    expect(isLocalRelayUrl(''), isTrue);
  });
}
