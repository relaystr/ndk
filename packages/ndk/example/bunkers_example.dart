import 'dart:developer';

import 'package:ndk/ndk.dart';

Future<void> main() async {
  final ndk = Ndk.emptyBootstrapRelaysConfig();

  try {
    await ndk.accounts.loginWithBunkerUrl(
      // Replace with the URL given by your remote signer
      bunkerUrl: "bunker://<pubkey>?relay=<wss://relay>&secret=<secret>",
      bunkers: ndk.bunkers,
    );

    log('Successfully logged in with bunker!');
    log('Logged in as: ${ndk.accounts.getPublicKey()}');

    // Test signing an event
    final event = Nip01Event(
      pubKey: ndk.accounts.getPublicKey()!,
      kind: 1,
      content: 'Hello from NIP-46 with new simplified API!',
      tags: [],
    );

    final signedEvent = await ndk.accounts.sign(event);
    log('Event signed successfully!');
    log('Event ID: ${signedEvent.id}');
  } catch (e) {
    log('Error: $e');
  }

  await ndk.destroy();
}
