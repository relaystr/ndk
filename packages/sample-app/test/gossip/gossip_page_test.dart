import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_demo/gossip/gossip_page.dart';
import 'package:ndk_demo/gossip/gossip_widgets.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

import 'mock_network.dart';

void main() {
  testWidgets('names the first of many until tapped', (tester) async {
    Future<void> show(int count) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CommaList([for (var i = 1; i <= count; i++) 'n$i'], limit: 3),
        ),
      ),
    );

    await show(4);
    expect(find.text('n1, n2, n3, n4'), findsOneWidget);

    await show(6);
    expect(find.text('n1, n2, n3 and 3 more'), findsOneWidget);
    await tester.tap(find.byType(CommaList));
    await tester.pump();
    expect(find.text('n1, n2, n3, n4, n5, n6 show less'), findsOneWidget);
  });

  testWidgets('asks for the pipelines while the engine is used', (
    tester,
  ) async {
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: Bip340EventVerifier(useIsolate: false),
        cache: MemCacheManager(),
        bootstrapRelays: const [],
      ),
    );
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: GossipPage(
          ndkFlutter: NdkFlutter(ndk: ndk),
          createDemo: null,
          onSettings: () => opened++,
        ),
      ),
    );

    expect(find.text('Load'), findsNothing);
    await tester.tap(find.text('Choose pipelines'));
    expect(opened, 1);
    await tester.runAsync(ndk.destroy);
  });

  testWidgets('walks from a post to a published reply', (tester) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    HttpOverrides.global = null;
    await tester.runAsync(() async {
      final network = MockNetwork();
      await network.start();
      network.addToAlicesOutbox([
        network.repost(
          embedded: Nip01EventModel.fromEntity(network.bobsNote).toJsonString(),
        ),
      ]);
      final (appNdk, gossip) = network.app(account: network.alicesAccount);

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
            createDemo: () => network.demo(appNdk, gossip),
            onSettings: () {},
          ),
        ),
      );
      expect(find.byType(TextField), findsNothing);
      await tap(find.text('Load'));
      await until(find.text('hello bob'));
      await until(find.text('Tagged: Bob'));
      expect(find.textContaining('reaches the inboxes of'), findsNothing);

      final relays = find.descendant(
        of: find.byType(ReadRelaysView),
        matching: find.byIcon(Icons.check_circle),
      );
      final relayCount = find.descendant(
        of: find.byType(ExpansionTile),
        matching: find.textContaining(RegExp(r'^\d+ relays?$')),
      );
      expect(relays, findsNothing);
      await tap(relayCount);
      await until(relays);
      await tap(relayCount);
      expect(relays, findsNothing);

      await tap(find.text('Root posts'));
      expect(find.text('hello bob'), findsNothing);
      expect(find.text('Showing 1 of 2 loaded posts.'), findsOneWidget);
      await until(find.text('Alice reposted'));
      await until(find.text('hello from bob'));
      await tap(find.text('All'));
      expect(find.text('hello bob'), findsOneWidget);

      await tap(find.text('Follows feed'));
      await tap(find.text('Load'));
      await until(find.text('hello from bob'));
      await until(find.text('Bob'));
      expect(find.textContaining('Tagged: '), findsNothing);

      tester.view.physicalSize = const Size(360, 480);
      await tester.pump();
      await tester.dragUntilVisible(
        find.text('Respond'),
        find.byType(ListView),
        const Offset(0, -100),
      );
      await tester.ensureVisible(find.text('Respond'));
      await tester.pump();
      final position = tester.getTopLeft(find.text('hello from bob'));
      for (final goBack in [
        () => tap(find.byType(BackButton)),
        () => tester.binding.handlePopRoute(),
      ]) {
        await tap(find.text('Respond'));
        await until(find.widgetWithText(AppBar, 'Respond'));
        expect(find.byType(TabBar), findsNothing);
        expect(find.text('Another post'), findsNothing);
        await goBack();
        await until(find.byType(TabBar));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(BackButton), findsNothing);
        expect(tester.getTopLeft(find.text('hello from bob')), position);
      }
      for (final goBack in [
        () => tap(find.byType(BackButton)),
        () => tester.binding.handlePopRoute(),
      ]) {
        await tap(find.text('Find replies'));
        await until(find.widgetWithText(AppBar, 'Replies'));
        expect(find.byType(TabBar), findsNothing);
        expect(find.text('Follows feed'), findsNothing);
        expect(find.text('Load'), findsNothing);
        await goBack();
        await until(find.byType(TabBar));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(BackButton), findsNothing);
        expect(tester.getTopLeft(find.text('hello from bob')), position);
      }
      tester.view.physicalSize = const Size(360, 1600);
      await tester.pump();
      await tap(find.widgetWithText(Tab, 'Publish'));
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.text('Another post'), findsOneWidget);
      await tap(find.widgetWithText(Tab, 'Read'));

      await tap(find.text('Respond'));
      await until(find.text('A reply reaches the inboxes of'));
      await until(
        find.text('Bob · author · ${shortRelay(network.bobsInbox.url)}'),
      );
      await tap(find.text('Reaction'));
      expect(find.text('A reaction reaches the inboxes of'), findsOneWidget);
      await tap(find.text('Reply'));
      await tap(find.text('Show relays'));
      await until(find.text('Where it would go'));
      await until(find.text('Bob'));
      expect(network.bobsInbox.receivedEvents, isEmpty);

      await tap(find.widgetWithText(FilledButton, 'Publish'));
      await until(find.text('Publish this?'));
      expect(network.bobsInbox.receivedEvents, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Publish').last);
      await tester.pump();
      await until(find.text('Every relay is accounted for.'));
      await until(
        find.text('accepted by ${shortRelay(network.bobsInbox.url)}'),
      );

      appNdk.accounts.logout();
      await until(find.text('Log in'));
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.text('Show relays'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await appNdk.destroy();
      await network.stop();
    });
  });
}
