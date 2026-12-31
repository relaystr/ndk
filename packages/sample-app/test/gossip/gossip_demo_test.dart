import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_demo/gossip/gossip_demo.dart';
import 'package:ndk_demo/network/network_settings.dart';

import 'mock_network.dart';

void main() {
  late MockNetwork network;

  group('demo', () {
    setUp(() async {
      network = MockNetwork();
      await network.start();
      addTearDown(network.stop);
    });

    late Ndk ndk;

    GossipDemo demoOf([
      Account? account,
      NetworkSettings settings = const NetworkSettings(),
    ]) {
      final (appNdk, gossip) = network.app(
        account: account,
        settings: settings,
      );
      ndk = appNdk;
      addTearDown(appNdk.destroy);
      final demo = network.demo(appNdk, gossip, settings: settings);
      addTearDown(demo.dispose);
      return demo;
    }

    for (final keepRelays in [false, true]) {
      test('reads posts from outboxes, keepRelays: $keepRelays', () async {
        final demo = demoOf(null, NetworkSettings(keepRelays: keepRelays));

        await demo.read(GossipDemoRead.posts, network.bob.publicKey);

        final result = demo.result!;
        expect(result.error, isNull);
        expect(result.relays, {
          network.bobsOutbox.url: {network.bob.publicKey},
        });
        expect(result.events.map((event) => event.id), [network.bobsNote.id]);
        expect(result.answeredPeople, {network.bob.publicKey});
        expect(demo.relayList!.readUrls, [network.bobsInbox.url]);
      });
    }

    test('reads mentions and replies from inboxes', () async {
      final demo = demoOf();

      await demo.read(GossipDemoRead.mentions, network.bob.publicKey);
      expect(demo.result!.relays.keys, [network.bobsInbox.url]);
      expect(demo.result!.events.map((event) => event.id), [
        network.mention.id,
      ]);

      await demo.read(GossipDemoRead.posts, network.bob.publicKey);
      await demo.readReplies(demo.result!.events.single);
      expect(demo.result!.relays.keys, [network.bobsInbox.url]);
      expect(demo.result!.events.map((event) => event.id), [
        network.mention.id,
      ]);
    });

    test('finds less on the bootstrap relays only', () async {
      final demo = demoOf()..routing = GossipDemoRouting.bootstrapOnly;

      await demo.read(GossipDemoRead.posts, network.bob.publicKey);

      expect(demo.result!.relays.keys, [network.bootstrap.url]);
      expect(demo.result!.events, isEmpty);
    });

    test('counts people without a relay list', () async {
      final demo = demoOf();
      final stranger = Bip340.generatePrivateKey().publicKey;

      await demo.read(GossipDemoRead.posts, stranger);

      expect(demo.result!.relays.keys, [network.bootstrap.url]);
      expect(demo.result!.withoutRelayList, {stranger});
    });

    test('names people from their outboxes, else discovery relays', () async {
      final demo = demoOf();
      final bob = network.bob.publicKey;
      final alice = network.alice.publicKey;
      expect(demo.nameOf(bob), startsWith('npub1'));

      final named = Completer<void>();
      demo.addListener(() {
        if (named.isCompleted) return;
        if (demo.nameOf(bob) == 'Bob' && demo.nameOf(alice) == 'Alice') {
          named.complete();
        }
      });
      await demo.read(GossipDemoRead.mentions, bob);

      await named.future.timeout(const Duration(seconds: 10));
    });

    test('finds who started a thread once that post is loaded', () async {
      final demo = demoOf();
      final bob = network.bob.publicKey;

      await demo.read(GossipDemoRead.mentions, bob);
      var audience = demo.audienceOf(network.mention);
      expect(audience.isRootAuthorUnknown, isTrue);
      expect(audience.people, [network.alice.publicKey, bob]);
      expect(audience.tagged, [bob]);

      await demo.read(GossipDemoRead.posts, bob);
      demo.choose(network.mention);
      await pumpEventQueue();
      audience = demo.audienceOf(network.mention);
      expect(audience.rootAuthor, bob);
      expect(audience.tagged, isEmpty);
    });

    test('shows root posts or replies only', () async {
      final demo = demoOf();
      final bob = network.bob.publicKey;

      await demo.read(GossipDemoRead.mentions, bob);
      final loaded = demo.result!.events;
      expect(demo.shownPosts, loaded);
      expect(loaded.map((post) => post.id), [network.mention.id]);

      demo.filter = GossipDemoFilter.roots;
      expect(demo.shownPosts, isEmpty);
      demo.filter = GossipDemoFilter.replies;
      expect(demo.shownPosts, loaded);

      await demo.read(GossipDemoRead.posts, bob);
      expect(demo.result!.events, hasLength(1));
      expect(demo.shownPosts, isEmpty);
      demo.filter = GossipDemoFilter.roots;
      expect(demo.shownPosts.single.id, network.bobsNote.id);

      await demo.readReplies(network.bobsNote);
      expect(demo.filter, GossipDemoFilter.all);

      demo.filter = GossipDemoFilter.replies;
      await demo.readReplies(network.bobsNote);
      expect(demo.filter, GossipDemoFilter.all);
    });

    test('shows reposts as root posts with the note they pass on', () async {
      final note = Nip01EventModel.fromEntity(network.bobsNote);
      final forged = {...note.toJson(), 'content': 'never said'};
      final embedding = network.repost(embedded: note.toJsonString());
      final forging = network.repost(
        embedded: jsonEncode(forged),
        createdAt: 1700000301,
      );
      final naming = network.repost(createdAt: 1700000302);
      final broken = network.repost(
        embedded: '{"id":3}',
        id: 'f' * 64,
        createdAt: 1700000303,
      );
      final reposts = [broken, naming, forging, embedding];
      network.addToAlicesOutbox(reposts);
      final demo = demoOf()..filter = GossipDemoFilter.roots;

      await demo.read(GossipDemoRead.posts, network.alice.publicKey);
      expect(demo.result!.events, hasLength(5));
      expect(demo.shownPosts, reposts);
      for (var i = 0; i < 100 && !demo.isOriginalMissing(broken); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }

      expect(demo.isOriginalMissing(broken), isTrue);
      for (final repost in [naming, forging, embedding]) {
        expect(demo.originalOf(repost)?.content, network.bobsNote.content);
      }
      demo.filter = GossipDemoFilter.replies;
      expect(demo.shownPosts.map((post) => post.id), [network.mention.id]);
    });

    test('returns to the lists that replies were opened from', () async {
      final demo = demoOf();
      await demo.read(GossipDemoRead.posts, network.bob.publicKey);
      demo.filter = GossipDemoFilter.roots;
      final feed = demo.result;
      final feedId = demo.listId;
      final relays = demo.relayList;
      expect(relays, isNotNull);

      await demo.readReplies(network.bobsNote);
      final replies = demo.result;
      final repliesId = demo.listId;
      await demo.readReplies(network.mention);
      expect({feedId, repliesId, demo.listId}, hasLength(3));
      expect(demo.earlierLists, 2);

      demo.goBack();
      expect(demo.result, same(replies));
      expect(demo.listId, repliesId);
      demo.goBack();
      expect(demo.result, same(feed));
      expect(demo.listId, feedId);
      expect(demo.relayList, same(relays));
      expect(demo.filter, GossipDemoFilter.roots);
      demo.goBack();
      expect(demo.result, same(feed));

      await demo.readReplies(network.bobsNote);
      await demo.read(GossipDemoRead.posts, network.bob.publicKey);
      expect(demo.earlierLists, 0);

      await demo.readReplies(network.bobsNote);
      demo.routing = GossipDemoRouting.bootstrapOnly;
      expect(demo.earlierLists, 0);
      expect(demo.result, isNull);
    });

    test('a quoted or mentioned post does not make a reply', () {
      final demo = demoOf();
      Nip01Event post(List<List<String>> tags) => Nip01Event(
        pubKey: network.alice.publicKey,
        kind: 1,
        tags: tags,
        content: '',
      );
      final id = network.bobsNote.id;

      expect(
        demo.isReply(
          post([
            ['q', id],
          ]),
        ),
        isFalse,
      );
      expect(
        demo.isReply(
          post([
            ['e', id, '', 'mention'],
          ]),
        ),
        isFalse,
      );
      expect(
        demo.isReply(
          post([
            ['e', id, '', 'root'],
          ]),
        ),
        isTrue,
      );
      expect(
        demo.isReply(
          post([
            ['e', id],
          ]),
        ),
        isTrue,
      );
    });

    test('names the same people as the routing', () async {
      final demo = demoOf(network.alicesAccount);
      await demo.read(GossipDemoRead.posts, network.bob.publicKey);
      demo.choose(network.mention);

      await demo.preview(GossipDemoAction.reply, 'hi');
      expect(
        demo.delivery!.recipients.keys,
        unorderedEquals(demo.audienceOf(network.mention).people),
      );

      await demo.preview(GossipDemoAction.reaction, '+');
      expect(demo.delivery!.recipients.keys, [
        demo.audienceOf(network.mention).author,
      ]);
    });

    test('tries suggested relays only when asked to', () async {
      final carol = Bip340.generatePrivateKey().publicKey;
      final suggested = network.bootstrap.url;
      Future<BroadcastDelivery> previewWith(NetworkSettings settings) async {
        final demo = demoOf(network.alicesAccount, settings)
          ..choose(
            Nip01Event(
              pubKey: network.bob.publicKey,
              kind: 1,
              tags: [
                ['p', carol, suggested],
              ],
              content: 'hello carol',
            ),
          );
        await demo.preview(GossipDemoAction.reply, 'hi');
        return demo.delivery!;
      }

      Iterable<String> targets(BroadcastDelivery delivery) =>
          delivery.targets.map((target) => target.target.relayUrl);

      final without = await previewWith(const NetworkSettings());
      expect(targets(without), isNot(contains(suggested)));
      expect(without.unresolvedRecipients, {carol});

      final tried = await previewWith(
        const NetworkSettings(useSuggestedRelays: true),
      );
      expect(targets(tried), contains(suggested));
      expect(tried.recipients[carol]!.isReached, isFalse);
    });

    test('follows the account of the app and leaves its Ndk open', () async {
      final demo = demoOf(network.alicesAccount);
      await demo.read(GossipDemoRead.posts, network.bob.publicKey);
      await demo.preview(GossipDemoAction.note, 'hi');
      expect(demo.delivery, isNotNull);

      ndk.accounts.logout();
      await pumpEventQueue();
      expect(demo.account, isNull);
      expect(demo.result, isNull);
      expect(demo.delivery, isNull);

      final other = network.demo(
        ndk,
        const NetworkSettings(usePipelines: true).createGossip()!,
      )..dispose();
      expect(other.account, isNull);
      final events = await ndk.requests
          .query(
            filter: Filter(ids: [network.bobsNote.id]),
            explicitRelays: [network.bobsOutbox.url],
            cacheRead: false,
          )
          .future;
      expect(events.single.id, network.bobsNote.id);
    });

    test('reads from everybody followed', () async {
      final many = [
        for (var i = 0; i < 400; i++) i.toRadixString(16).padLeft(64, '0'),
      ];
      final alice = network.alice;
      network.followLists[alice.publicKey] = network.follows([
        ...many,
        network.bob.publicKey,
      ]);
      final demo = demoOf();

      await demo.read(GossipDemoRead.follows, alice.publicKey);

      expect(demo.result!.people, {...many, network.bob.publicKey});
      expect(demo.result!.events.single.id, network.bobsNote.id);
    });

    test('says when nobody is followed', () async {
      final demo = demoOf();

      await demo.read(GossipDemoRead.follows, network.bob.publicKey);

      expect(demo.result!.isDone, isTrue);
      expect('${demo.result!.error}', contains('No follow list'));
    });

    for (final action in [GossipDemoAction.reply, GossipDemoAction.reaction]) {
      test('shows where a ${action.name} goes, then sends it', () async {
        final demo = demoOf(network.alicesAccount)..choose(network.bobsNote);
        final expected = {network.alicesOutbox.url, network.bobsInbox.url};
        Set<String> urls() => {
          for (final target in demo.delivery!.targets) target.target.relayUrl,
        };

        await demo.preview(action, '+');
        expect(demo.publishError, isNull);
        expect(demo.isPreview, isTrue);
        expect(urls(), expected);
        expect(network.bobsInbox.receivedEvents, isEmpty);
        expect(network.alicesOutbox.receivedEvents, isEmpty);

        await demo.publish(action, '+');
        expect(demo.publishError, isNull);
        expect(demo.isPreview, isFalse);
        expect(demo.isPublishing, isFalse);
        expect(urls(), expected);
        expect(demo.delivery!.recipients.keys, [network.bob.publicKey]);
        expect(
          demo.delivery!.recipients[network.bob.publicKey]!.isReached,
          isTrue,
        );
      });
    }

    test('a read-only account can look but not publish', () async {
      final demo = demoOf(
        Account(
          type: AccountType.publicKey,
          pubkey: network.alice.publicKey,
          signer: Bip340EventSigner(
            privateKey: null,
            publicKey: network.alice.publicKey,
          ),
        ),
      )..choose(network.bobsNote);

      await demo.preview(GossipDemoAction.reply, 'hi');
      expect(demo.delivery!.targets, hasLength(2));
      expect(demo.canPublish, isFalse);

      await demo.publish(GossipDemoAction.reply, 'hi');
      expect(demo.isPreview, isTrue);
      expect(network.bobsInbox.receivedEvents, isEmpty);
    });
  });

  test('takes events from what is pasted', () {
    final pubkey = Bip340.generatePrivateKey().publicKey;
    final npub = Nip19.encodePubKey(pubkey);

    expect(parseEventReference(Nip19.encodeNoteId(pubkey))?.$1, pubkey);
    expect(parseEventReference(Nip19.encodePrivateKey(pubkey)), isNull);
    expect(parseEventReference(npub), isNull);
  });
}
