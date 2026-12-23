import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:ndk_core/domain_layer/entities/nostr_message_raw.dart';
import 'package:ndk_core/ndk_core.dart';
import 'package:ndk_core/shared/decode_nostr_msg/decode_nostr_msg.dart';
import 'package:test/test.dart';

void main() {
  group('decodeNostrMsg EVENT created_at', () {
    test('a valid event at 0 is decoded and verified', () async {
      final keys = Bip340.generatePrivateKey();
      final id = sha256
          .convert(
            utf8.encode(jsonEncode([0, keys.publicKey, 0, 1, [], 'hello'])),
          )
          .toString();

      final message = decodeNostrMsg(
        jsonEncode([
          'EVENT',
          'sub',
          {
            'id': id,
            'pubkey': keys.publicKey,
            'created_at': 0,
            'kind': 1,
            'tags': [],
            'content': 'hello',
            'sig': Bip340.sign(id, keys.privateKey!),
          },
        ]),
      );

      final event = message.nip01Event!;
      expect(event.createdAt, 0);
      expect(
        await Bip340EventVerifier(useIsolate: false).verify(event),
        isTrue,
      );
    });

    for (final (name, fields) in [
      ('missing', <String, dynamic>{}),
      ('null', {'created_at': null}),
      ('a string', {'created_at': '1234567890'}),
    ]) {
      test('$name makes the message unknown', () {
        final message = decodeNostrMsg(
          jsonEncode([
            'EVENT',
            'sub',
            {
              'id': 'id',
              'pubkey': 'pubkey',
              'kind': 1,
              'tags': [],
              'content': 'hello',
              'sig': 'sig',
              ...fields,
            },
          ]),
        );

        expect(message.type, NostrMessageRawType.unknown);
        expect(message.nip01Event, isNull);
      });
    }
  });
}
