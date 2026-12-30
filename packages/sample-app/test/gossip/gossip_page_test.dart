import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_demo/gossip/gossip_page.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

import 'mock_network.dart';

void main() {
  testWidgets('walks from a post to a published reply', (tester) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    HttpOverrides.global = null;
    await tester.runAsync(() async {
      final network = MockNetwork();
      await network.start();
      final appNdk = Ndk(
        NdkConfig(
          eventVerifier: Bip340EventVerifier(useIsolate: false),
          cache: MemCacheManager(),
          bootstrapRelays: [network.bootstrap.url],
        ),
      );
      appNdk.accounts.loginPrivateKey(
        pubkey: network.alice.publicKey,
        privkey: network.alice.privateKey!,
      );

      Future<void> until(Finder finder) async {
        for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(finder, findsWidgets);
      }

      Future<void> tap(Finder button) async {
        await tester.ensureVisible(button);
        await tester.tap(button);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await tester.pumpWidget(
        MaterialApp(
          home: GossipPage(
            ndkFlutter: NdkFlutter(ndk: appNdk),
            createDemo: network.demo,
          ),
        ),
      );
      await tester.enterText(
        find.byType(TextField).first,
        Nip19.encodePubKey(network.bob.publicKey),
      );
      await tap(find.text('Load'));
      await until(find.text('hello from bob'));
      await until(find.text('Bob'));
      await until(find.text('Bob · author · 1 inbox'));

      await tap(find.text('Respond'));
      await tap(find.text('Show relays'));
      await until(find.text('Where it would go'));
      await until(find.text('Bob'));
      expect(network.bobsInbox.receivedEvents, isEmpty);

      await tap(find.widgetWithText(FilledButton, 'Publish'));
      await until(find.text('Publish to 2 relays?'));
      await tester.tap(find.widgetWithText(FilledButton, 'Publish').last);
      await tester.pump();
      await until(find.text('Every relay is accounted for.'));
      await until(find.text('accepted by 1 of 1 relay'));

      await tester.pumpWidget(const SizedBox());
      await appNdk.destroy();
      await network.stop();
    });
  });
}
