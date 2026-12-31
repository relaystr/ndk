import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_demo/gossip/gossip_page.dart';
import 'package:ndk_demo/gossip/gossip_people.dart';
import 'package:ndk_demo/gossip/gossip_widgets.dart';
import 'package:ndk_demo/l10n/generated/sample_app_localizations.dart';
import 'package:ndk_demo/profile_page.dart';
import 'package:ndk_flutter/l10n/app_localizations.dart' as ndk_flutter;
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

    expect(find.byType(ReadRelaysView), findsNothing);
    await tester.tap(find.text('Choose pipelines'));
    expect(opened, 1);
    await tester.runAsync(ndk.destroy);
  });

  testWidgets('opens posts in place and publishes', (tester) async {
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

      Future<void> settle() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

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
        await settle();
      }

      Finder person(String name) => find.widgetWithText(PersonLink, name);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            SampleAppLocalizations.delegate,
            ndk_flutter.AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: GossipPage(
            ndkFlutter: NdkFlutter(ndk: appNdk),
            createDemo: () => network.demo(appNdk, gossip),
            onSettings: () {},
          ),
        ),
      );
      await settle();
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(TabBar), findsNothing);
      expect(find.text('Bootstrap relays only'), findsNothing);

      await until(find.text('Showing 1 of 2 loaded posts.'));
      expect(find.text('hello bob'), findsNothing);
      await tap(find.text('Conversations'));
      expect(find.text('hello bob'), findsOneWidget);
      await until(
        find.descendant(
          of: find.byType(ParentNote),
          matching: find.text('hello from bob'),
        ),
      );
      await until(
        find.descendant(of: find.byType(TaggedPeople), matching: person('Bob')),
      );
      expect(find.textContaining('Relays declared by'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(GossipNote),
          matching: find.byType(NPicture),
        ),
        findsNWidgets(tester.widgetList(find.byType(PersonLink)).length),
      );

      final relays = find.descendant(
        of: find.byType(ReadRelaysView),
        matching: find.byIcon(Icons.check_circle),
      );
      final relayCount = find.descendant(
        of: find.byType(ExpansionTile),
        matching: find.textContaining(
          RegExp(r'^Searched \d+ relays? for posts$'),
        ),
      );
      expect(relays, findsNothing);
      await tap(relayCount);
      await until(relays);
      await tap(relayCount);
      expect(relays, findsNothing);

      await tap(find.text('New threads'));
      expect(find.text('hello bob'), findsNothing);
      await until(find.text('reposted'));
      await until(find.text('hello from bob'));

      await tap(find.text('Mentions'));
      await until(find.text('Posts that mention you'));
      expect(find.text('New threads'), findsNothing);
      expect(find.text('Conversations'), findsNothing);

      await tap(find.text('Follows feed'));
      expect(find.text('New threads'), findsOneWidget);
      await until(find.text('hello from bob'));
      await until(person('Bob'));
      expect(find.byType(TaggedPeople), findsNothing);

      await tap(person('Bob'));
      await until(find.byType(ProfilePage));
      expect(
        tester.widget<ProfilePage>(find.byType(ProfilePage)).initialPubkey,
        network.bob.publicKey,
      );
      expect(find.byType(BackButton), findsNothing);
      await tester.binding.handlePopRoute();
      await settle();
      expect(find.byType(ProfilePage), findsNothing);

      tester.view.physicalSize = const Size(360, 480);
      await tester.pump();
      await tester.dragUntilVisible(
        find.text('Open post'),
        find.byType(ListView),
        const Offset(0, -100),
      );
      await tester.ensureVisible(find.text('Open post'));
      await tester.pump();
      final position = tester.getTopLeft(find.text('hello from bob'));
      for (final (open, goBack) in [
        (find.text('Open post'), () => tap(find.byType(BackButton))),
        (find.text('hello from bob'), tester.binding.handlePopRoute),
      ]) {
        await tap(open);
        expect(find.widgetWithText(AppBar, 'Gossip'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.text('Follows feed'), findsNothing);
        expect(find.text('hello from bob'), findsOneWidget);
        expect(find.text('Open post'), findsNothing);
        await goBack();
        await settle();
        expect(find.byType(BackButton), findsNothing);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(tester.getTopLeft(find.text('hello from bob')), position);
      }
      tester.view.physicalSize = const Size(360, 1600);
      await tester.pump();

      await tap(find.text('hello from bob'));
      await until(find.text('hello bob'));
      expect(find.byType(ParentNote), findsNothing);
      await tap(find.text('hello bob'));
      final parent = find.descendant(
        of: find.byType(ParentNote),
        matching: find.text('hello from bob'),
      );
      expect(parent, findsOneWidget);
      await tap(parent);
      expect(find.byType(ParentNote), findsNothing);
      await tap(find.byType(BackButton));
      expect(parent, findsOneWidget);
      await tap(find.byType(BackButton));
      expect(find.text('hello from bob'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);

      expect(find.byType(TextField), findsNothing);
      await until(find.text('Searched 1 relay for replies'));
      await tap(find.text('React'));
      expect(find.text('Your reaction'), findsOneWidget);
      expect(find.text('A reaction reaches the inboxes of'), findsOneWidget);
      await tap(find.text('Reply'));
      await until(find.text('A reply reaches the inboxes of'));
      final form = find.ancestor(
        of: find.text('Your reply'),
        matching: find.byType(Card),
      );
      expect(
        find.descendant(of: form, matching: find.byType(TextField)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: form, matching: find.byType(ReadRelaysView)),
        findsNothing,
      );
      await until(
        find.text('Bob · author · ${shortRelay(network.bobsInbox.url)}'),
      );
      await tester.enterText(find.byType(TextField), 'hi bob');
      await settle();
      await tap(find.text('Show relays'));
      await until(find.text('Where it would go'));
      expect(network.bobsInbox.receivedEvents, isEmpty);

      Future<void> publish({String leaves = ''}) async {
        final received = network.bobsInbox.receivedEvents.length;
        await tap(find.widgetWithText(FilledButton, 'Publish'));
        await until(find.text('Publish this?'));
        expect(network.bobsInbox.receivedEvents, hasLength(received));
        await tester.tap(find.widgetWithText(FilledButton, 'Publish').last);
        await tester.pump();
        await until(find.text('Every relay is accounted for.'));
        await settle();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          leaves,
        );
      }

      await publish();
      await until(
        find.text('accepted by ${shortRelay(network.bobsInbox.url)}'),
      );

      await tap(find.byType(BackButton));
      await tap(find.byType(FloatingActionButton));
      expect(find.text('New post'), findsOneWidget);
      expect(find.text('Where it went'), findsNothing);
      await tester.enterText(find.byType(TextField), 'hello all');
      await settle();
      network.alicesOutbox
        ..rejectFirstEventPublishes = 1
        ..rejectEventMessage = 'invalid: event too large';
      await tap(find.text('Show relays'));
      await until(find.text('Nobody else is notified.'));
      await publish(leaves: 'hello all');
      await tap(find.text('Show relays'));
      await until(find.text('Where it would go'));
      await publish();
      await tester.binding.handlePopRoute();
      await settle();
      expect(find.byType(TextField), findsNothing);

      await tap(find.text('hello from bob'));
      appNdk.accounts.logout();
      await until(find.text('Log in'));
      expect(find.byType(BackButton), findsNothing);
      expect(find.byType(FloatingActionButton), findsNothing);
      network.login(appNdk, network.alicesAccount);
      await until(find.text('hello from bob'));

      await tester.pumpWidget(const SizedBox());
      await appNdk.destroy();
      await network.stop();
    });
  });
}
