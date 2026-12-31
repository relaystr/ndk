import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ndk/entities.dart' show ReadWriteMarker;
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
      await demo.openPost(demo.result!.events.single);
      expect(demo.result!.relays.keys, [network.bobsInbox.url]);
      expect(demo.result!.events.map((event) => event.id), [
        network.mention.id,
      ]);
    });

    test('searches all inboxes for mentions and replies', () async {
      final bob = network.bob;
      final inboxes = [
        network.bobsInbox.url,
        network.alicesOutbox.url,
        network.bootstrap.url,
        network.indexer.url,
      ];
      network.relayLists[bob] = network.relayList(bob, {
        network.bobsOutbox.url: ReadWriteMarker.writeOnly,
        for (final url in inboxes) url: ReadWriteMarker.readOnly,
      });
      final demo = demoOf();

      await demo.read(GossipDemoRead.mentions, bob.publicKey);
      expect(demo.result!.relays.keys, unorderedEquals(inboxes));

      await demo.read(GossipDemoRead.posts, bob.publicKey);
      await demo.openPost(demo.shownPosts.single);
      expect(demo.result!.relays.keys, unorderedEquals(inboxes));
      expect(demo.shownPosts.single.id, network.mention.id);
    });

    test('searches the inboxes of a reposted author for replies', () async {
      final repost = network.repost(
        embedded: Nip01EventModel.fromEntity(network.bobsNote).toJsonString(),
      );
      network.addToAlicesOutbox([repost]);
      final demo = demoOf();
      await demo.read(GossipDemoRead.posts, network.alice.publicKey);
      await pumpEventQueue();

      await demo.openPost(demo.originalOf(repost)!);

      expect(demo.result!.relays.keys, [network.bobsInbox.url]);
      expect(demo.shownPosts.single.id, network.mention.id);
    });

    test('loads the post that a reply answers', () async {
      final demo = demoOf();
      final lost = network.reply(to: 'f' * 64);
      network.addToAlicesOutbox([lost]);

      await demo.read(GossipDemoRead.posts, network.alice.publicKey);
      demo.filter = GossipDemoFilter.conversations;
      expect(demo.shownPosts, hasLength(2));
      expect(demo.isParentMissing(lost), isFalse);
      for (var i = 0; i < 100 && !demo.isParentMissing(lost); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }

      expect(demo.isParentMissing(lost), isTrue);
      expect(demo.parentOf(lost), isNull);
      expect(demo.parentOf(network.mention)?.id, network.bobsNote.id);

      await demo.openPost(network.mention);
      expect(demo.parentOf(demo.target!)?.id, network.bobsNote.id);
      expect(demo.audienceOf(demo.target!).rootAuthor, network.bob.publicKey);
      await demo.openPost(demo.parentOf(demo.target!)!);
      expect(demo.result!.relays.keys, [network.bobsInbox.url]);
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

    test('shows new threads or conversations', () async {
      final demo = demoOf()..filter = GossipDemoFilter.conversations;

      await demo.read(GossipDemoRead.posts, network.bob.publicKey);
      expect(demo.result!.events, hasLength(1));
      expect(demo.shownPosts, isEmpty);
      demo.filter = GossipDemoFilter.threads;
      expect(demo.shownPosts.single.id, network.bobsNote.id);

      await demo.openPost(network.bobsNote);
      expect(demo.shownPosts.map((post) => post.id), [network.mention.id]);
      demo.goBack();
      expect(demo.shownPosts.single.id, network.bobsNote.id);
    });

    test('shows everything that mentions somebody', () async {
      final repost = network.repost(
        embedded: Nip01EventModel.fromEntity(network.bobsNote).toJsonString(),
      );
      network.bobsInbox.textNotes = {
        ...?network.bobsInbox.textNotes,
        Bip340.generatePrivateKey(): repost,
      };
      final demo = demoOf();

      for (final filter in GossipDemoFilter.values) {
        demo.filter = filter;
        await demo.read(GossipDemoRead.mentions, network.bob.publicKey);
        expect(demo.shownPosts.map((post) => post.id), [
          repost.id,
          network.mention.id,
        ]);
      }
    });

    test('shows reposts as new threads with the note they pass on', () async {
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
      final demo = demoOf()..filter = GossipDemoFilter.threads;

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
      demo.filter = GossipDemoFilter.conversations;
      expect(demo.shownPosts.map((post) => post.id), [network.mention.id]);
    });

    test('returns to the lists that posts were opened from', () async {
      final demo = demoOf();
      await demo.read(GossipDemoRead.posts, network.bob.publicKey);
      demo.filter = GossipDemoFilter.threads;
      final feed = demo.result;
      final feedId = demo.listId;

      await demo.openPost(network.bobsNote);
      final replies = demo.result;
      final repliesId = demo.listId;
      await demo.openPost(network.mention);
      expect({feedId, repliesId, demo.listId}, hasLength(3));
      expect(demo.target, same(network.mention));
      expect(demo.earlierLists, 2);

      demo.goBack();
      expect(demo.result, same(replies));
      expect(demo.target, same(network.bobsNote));
      expect(demo.listId, repliesId);
      demo.goBack();
      expect(demo.result, same(feed));
      expect(demo.listId, feedId);
      expect(demo.target, isNull);
      expect(demo.filter, GossipDemoFilter.threads);
      demo.goBack();
      expect(demo.result, same(feed));

      await demo.openPost(network.bobsNote);
      await demo.read(GossipDemoRead.posts, network.bob.publicKey);
      expect(demo.earlierLists, 0);

      await demo.openPost(network.bobsNote);
      ndk.accounts.loginPublicKey(pubkey: network.alice.publicKey);
      await pumpEventQueue();
      expect(demo.target, isNull);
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

    test('tells when no relay took what was published', () async {
      final demo = demoOf(network.alicesAccount)..choose(network.bobsNote);
      Future<bool> publish() => demo.publish(GossipDemoAction.reply, 'hi');
      for (final relay in [network.alicesOutbox, network.bobsInbox]) {
        relay
          ..rejectFirstEventPublishes = 1
          ..rejectEventMessage = 'invalid: event too large';
      }

      expect(await publish(), isFalse);
      expect(demo.isPublishing, isFalse);
      network.bobsInbox.rejectFirstEventPublishes = 1;
      expect(await publish(), isTrue);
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

        expect(await demo.publish(action, '+'), isTrue);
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
}
