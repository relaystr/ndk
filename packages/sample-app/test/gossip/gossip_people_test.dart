import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_demo/gossip/gossip_people.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

void main() {
  late Ndk ndk;
  final pubkeys = [
    for (var i = 1; i <= 12; i++) i.toRadixString(16).padLeft(64, '0'),
  ];

  setUp(
    () => ndk = Ndk(
      NdkConfig(
        eventVerifier: Bip340EventVerifier(useIsolate: false),
        cache: MemCacheManager(),
        bootstrapRelays: const [],
      ),
    ),
  );
  tearDown(() => ndk.destroy());

  GossipPeople peopleWith(Map<String, Metadata> profiles) => GossipPeople(
    ndkFlutter: NdkFlutter(ndk: ndk),
    nameOf: (pubkey) => profiles[pubkey]?.name ?? 'npub1$pubkey',
    profileOf: (pubkey) => profiles[pubkey],
  );

  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SizedBox(width: 320, child: child)),
    ),
  );

  testWidgets('only shows pictures from public hosts', (tester) async {
    for (final (picture, isShown) in [
      ('https://a.test/me', true),
      ('http://a.test/me.png', false),
      ('https://192.168.1.1/me.png', false),
      ('', false),
    ]) {
      final profile = Metadata(
        pubKey: pubkeys.first,
        name: '🦄 with a very long name ' * 5,
        picture: picture,
      );
      await show(
        tester,
        PersonLink(pubkeys.first, people: peopleWith({pubkeys.first: profile})),
      );
      expect(
        tester.widget<NPicture>(find.byType(NPicture)).metadata!.picture,
        isShown ? picture : null,
      );
      expect(find.byType(Image), isShown ? findsOneWidget : findsNothing);
      if (!isShown) expect(find.text('🦄'), findsOneWidget);
    }
  });

  testWidgets('shows the first of many tagged people, named ones first', (
    tester,
  ) async {
    final named = pubkeys.last;
    await show(
      tester,
      TaggedPeople(
        pubkeys,
        people: peopleWith({named: Metadata(pubKey: named, name: 'Zoe')}),
        limit: 3,
      ),
    );

    expect(find.byType(PersonLink), findsNWidgets(3));
    expect(
      tester.widget<PersonLink>(find.byType(PersonLink).first).pubkey,
      named,
    );
    await tester.tap(find.text('and 9 more'));
    await tester.pump();
    expect(find.byType(PersonLink), findsNWidgets(12));
    await tester.tap(find.text('Show less'));
    await tester.pump();
    expect(find.byType(PersonLink), findsNWidgets(3));
  });
}
