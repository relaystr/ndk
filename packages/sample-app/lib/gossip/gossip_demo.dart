// The gossip API is what this shows, and may still change.
// ignore_for_file: experimental_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk/shared/nips/nip10/reply.dart';
import 'package:ndk/shared/nips/nip18/repost.dart';
import 'package:ndk/shared/nips/nip25/reactions.dart';

import '../network/network_settings.dart';
import 'reply_audience.dart';
import 'reposted.dart';

/// How the relays of a request are chosen.
enum GossipDemoRouting {
  /// by the gossip routing of the app
  gossip,

  /// without gossip, to compare with
  bootstrapOnly,
}

/// What is read.
enum GossipDemoRead { follows, posts, mentions }

/// Which of the loaded posts are shown. Reposts count as root posts.
enum GossipDemoFilter { all, roots, replies }

/// What is published.
enum GossipDemoAction { reply, reaction, note }

/// One request and the relays it was sent to.
class GossipReadResult {
  GossipReadResult(this.title);

  /// what was asked for
  final String title;

  /// users asked for on each relay, empty when the request names none
  final Map<String, Set<String>> relays = {};

  /// relays that took over for ones that failed
  final Set<String> replacements = {};

  /// what each relay did with the request
  Map<String, RelayRequestOutcome> outcomes = const {};

  /// the notes received, newest first
  List<Nip01Event> events = const [];

  /// users without a known relay list, asked for on the bootstrap relays
  Set<String> withoutRelayList = const {};

  /// how long it took, null while it runs
  Duration? took;

  /// why it failed
  Object? error;

  bool get isDone => took != null;

  /// every user the request was about
  Set<String> get people => {for (final users in relays.values) ...users};

  /// users for whom at least one relay answered in full
  Set<String> get answeredPeople => {
    for (final MapEntry(key: url, value: users) in relays.entries)
      if (outcomes[url]?.status == RelayRequestStatus.eose) ...users,
  };

  void _add(ExecutionPlan plan) {
    for (final subrequest in plan.subrequests) {
      final url = subrequest.targetRelay;
      if (plan.followUpTo != null && !relays.containsKey(url)) {
        replacements.add(url);
      }
      relays.putIfAbsent(url, () => {}).addAll([
        for (final filter in subrequest.filters) ...[
          ...?filter.authors,
          ...?filter.pTags,
        ],
      ]);
    }
  }
}

/// What was shown before the replies to one of its posts.
typedef _EarlierList = ({
  GossipReadResult result,
  UserRelayList? relayList,
  GossipDemoFilter filter,
  int id,
});

/// Reads and publishes through the pipelines with gossip routing.
///
/// It uses the [Ndk] of the app, which has to route with the same [Gossip], and
/// acts for whoever is logged in there.
class GossipDemo extends ChangeNotifier {
  GossipDemo({
    required this._ndk,
    required this._gossip,
    this.discoveryRelays = NetworkSettings.defaultDiscoveryRelays,
    this.useSuggestedRelays = false,
    this.timeout = const Duration(seconds: 10),
  }) {
    _pubkey = account?.pubkey;
    _accountChanges = _ndk.accounts.authStateChanges.listen(_accountChanged);
  }

  static const _maxNameLength = 40;

  /// how many posts are shown
  static const maxPosts = 50;

  static const _feedKinds = [Nip01Event.kTextNodeKind, Repost.kKind];

  /// how many people tagged in a listed post have their profiles loaded
  static const _maxTaggedProfiles = 9;

  final Ndk _ndk;
  final Gossip _gossip;
  final List<String> discoveryRelays;
  final Duration timeout;

  /// Whether the [Gossip] publishes to relays that tags suggest, for people
  /// without a relay list.
  final bool useSuggestedRelays;

  late final StreamSubscription<Account?> _accountChanges;
  String? _pubkey;
  GossipDemoRouting _routing = GossipDemoRouting.gossip;
  GossipDemoFilter _filter = GossipDemoFilter.all;
  final List<_EarlierList> _earlier = [];
  int _listId = 0;
  int _lastListId = 0;
  bool _disposed = false;

  final Map<String, Metadata> _profiles = {};
  final Set<String> _wantedProfiles = {};
  final Set<String> _requestedProfiles = {};
  Timer? _profileTimer;

  final Map<String, Nip01Event?> _originals = {};
  final Set<String> _requestedOriginals = {};
  final List<Nip01Event> _wantedOriginals = [];
  Timer? _originalsTimer;

  final Map<String, ReplyAudience> _audiences = {};
  final Map<String, List<String>> _inboxes = {};

  CacheManager get _cache => _ndk.config.cache;
  List<String> get bootstrapRelays => _ndk.config.bootstrapRelays;
  Account? get account => _ndk.accounts.getLoggedAccount();
  GossipDemoRouting get routing => _routing;

  /// Tells the lists that [goBack] moves between apart.
  int get listId => _listId;

  /// How many lists [goBack] can return to.
  int get earlierLists => _earlier.length;

  /// Shows the list again from which [readReplies] was called.
  void goBack() {
    if (_earlier.isEmpty) return;
    final earlier = _earlier.removeLast();
    result = earlier.result;
    relayList = earlier.relayList;
    _filter = earlier.filter;
    _listId = earlier.id;
    _completeShownPosts();
    _notify();
  }

  GossipDemoFilter get filter => _filter;

  set filter(GossipDemoFilter value) {
    if (value == _filter) return;
    _filter = value;
    _completeShownPosts();
    _notify();
  }

  /// The loaded posts that pass the [filter], newest first, at most [maxPosts].
  List<Nip01Event> get shownPosts => [
    ...?result?.events
        .where(
          (post) => switch (_filter) {
            GossipDemoFilter.all => true,
            GossipDemoFilter.roots => !isReply(post),
            GossipDemoFilter.replies => isReply(post),
          },
        )
        .take(maxPosts),
  ];

  /// Whether [post] answers another one. Quoting or mentioning one is no reply.
  bool isReply(Nip01Event post) => audienceOf(post).rootId != null;

  /// the latest request
  GossipReadResult? result;

  /// the relays declared by the person last read for
  UserRelayList? relayList;

  /// the event to reply or react to
  Nip01Event? target;

  /// Where the event would go, or went. See [isPreview].
  BroadcastDelivery? delivery;

  /// whether nothing has been sent yet
  bool isPreview = true;

  bool isPublishing = false;
  String? publishError;
  int _draft = 0;

  bool get canPublish => account?.signer.canSign() ?? false;

  /// The profile name of [pubkey], or its shortened npub until that is known.
  String nameOf(String pubkey) {
    final profile = _profiles[pubkey];
    for (final name in [profile?.displayName, profile?.name]) {
      final line = name?.trim().replaceAll(RegExp(r'\s+'), ' ') ?? '';
      if (line.isEmpty) continue;
      return line.runes.length > _maxNameLength
          ? '${String.fromCharCodes(line.runes.take(_maxNameLength))}…'
          : line;
    }
    final npub = Nip19.encodePubKey(pubkey);
    return '${npub.substring(0, 10)}…${npub.substring(npub.length - 4)}';
  }

  /// Whom a reply to [post] is meant for.
  ReplyAudience audienceOf(Nip01Event post) =>
      _audiences[post.id] ??= ReplyAudience.of(post);

  /// The inboxes [pubkey] declared, null while they are not known.
  List<String>? inboxesOf(String pubkey) => _inboxes[pubkey];

  /// The note that [repost] passes on, null while or as long as it is not found.
  Nip01Event? originalOf(Nip01Event repost) => _originals[repost.id];

  /// Whether the note that [repost] passes on was looked for in vain.
  bool isOriginalMissing(Nip01Event repost) =>
      _originals.containsKey(repost.id) && _originals[repost.id] == null;

  /// Loads the names, and the reposted notes, that the shown posts need.
  void _completeShownPosts() {
    final posts = shownPosts;
    _wantProfiles({
      for (final post in posts) ...[
        ..._peopleOf(post),
        if (originalOf(post) case final original?) ..._peopleOf(original),
      ],
    });
    for (final post in posts) {
      if (isRepost(post) && _requestedOriginals.add(post.id)) {
        unawaited(_loadOriginal(post));
      }
    }
  }

  static Iterable<String> _peopleOf(Nip01Event post) => [
    post.pubKey,
    ...taggedIn(post).take(_maxTaggedProfiles),
  ];

  /// Takes the note embedded in [repost], or asks relays for it together with
  /// others that are missing.
  Future<void> _loadOriginal(Nip01Event repost) async {
    final embedded = embeddedIn(repost);
    if (embedded != null && await _isAuthentic(embedded)) {
      _showOriginals({repost.id: embedded});
      return;
    }
    if (_disposed) return;
    _wantedOriginals.add(repost);
    _originalsTimer ??= Timer(
      const Duration(milliseconds: 200),
      _fetchOriginals,
    );
  }

  Future<bool> _isAuthentic(Nip01Event event) async {
    try {
      return await _ndk.config.eventVerifier.verify(event);
    } catch (_) {
      return false;
    }
  }

  Future<void> _fetchOriginals() async {
    _originalsTimer = null;
    final reposts = _wantedOriginals.toList();
    _wantedOriginals.clear();
    final authors = <String>{};
    final ids = <String>{};
    final idsWithoutAuthor = <String>{};
    for (final repost in reposts) {
      final id = repostedId(repost);
      final author = repostedAuthor(repost);
      if (id == null) continue;
      if (author != null) authors.add(author);
      (author == null ? idsWithoutAuthor : ids).add(id);
    }
    final found = await Future.wait([
      if (ids.isNotEmpty) _loadNotes(ids, authors: authors),
      if (idsWithoutAuthor.isNotEmpty) _loadNotes(idsWithoutAuthor),
    ]);
    final notes = {
      for (final events in found)
        for (final event in events) event.id: event,
    };
    _showOriginals({
      for (final repost in reposts) repost.id: notes[repostedId(repost)],
    });
  }

  Future<List<Nip01Event>> _loadNotes(
    Set<String> ids, {
    Iterable<String>? authors,
  }) async {
    try {
      return await _ndk.requests
          .query(
            filter: Filter(
              kinds: const [Nip01Event.kTextNodeKind],
              ids: ids.toList(),
              authors: authors?.toList(),
            ),
            timeout: timeout,
          )
          .future;
    } catch (_) {
      return const [];
    }
  }

  void _showOriginals(Map<String, Nip01Event?> originals) {
    _originals.addAll(originals);
    _wantProfiles({
      for (final original in originals.values.nonNulls) ..._peopleOf(original),
    });
    _notify();
  }

  /// Looks in the cache for who started the thread of [post], as NDK does.
  Future<void> _findRootAuthor(Nip01Event post) async {
    final audience = audienceOf(post);
    if (!audience.isRootAuthorUnknown) return;
    final root = await _cache.loadEvent(audience.rootId!);
    if (root == null) return;
    _audiences[post.id] = ReplyAudience.of(post, knownRootAuthor: root.pubKey);
    _wantProfiles([root.pubKey]);
    _notify();
  }

  Future<void> _loadInboxes(Iterable<String> pubkeys) async {
    for (final pubkey in pubkeys) {
      final list = await _cache.loadUserRelayList(pubkey);
      _inboxes[pubkey] = list?.readUrls.toList() ?? const [];
    }
    _notify();
  }

  /// Loads the profiles of [pubkeys] together with others wanted shortly after,
  /// from their outboxes and then from the discovery relays.
  void _wantProfiles(Iterable<String> pubkeys) {
    if (_disposed) return;
    _wantedProfiles.addAll(
      pubkeys.where((pubkey) => !_requestedProfiles.contains(pubkey)),
    );
    if (_wantedProfiles.isEmpty) return;
    _profileTimer ??= Timer(const Duration(milliseconds: 200), _loadProfiles);
  }

  Future<void> _loadProfiles() async {
    _profileTimer = null;
    final wanted = _wantedProfiles.toList();
    _wantedProfiles.clear();
    _requestedProfiles.addAll(wanted);
    void show(Metadata profile) {
      _profiles[profile.pubKey] = profile;
      _notify();
    }

    final metadata = _ndk.metadata;
    final fromOutboxes = await metadata.loadMetadatas(
      wanted,
      null,
      onLoad: show,
    );
    fromOutboxes.forEach(show);
    await _loadInboxes(wanted);

    final missing = [
      for (final pubkey in wanted)
        if (!_profiles.containsKey(pubkey)) pubkey,
    ];
    if (_disposed || missing.isEmpty) return;
    await metadata.loadMetadatas(
      missing,
      RelaySet(
        name: 'discovery',
        pubKey: '',
        direction: RelayDirection.outbox,
        relaysMap: {for (final url in discoveryRelays) url: const []},
      ),
      onLoad: show,
    );
  }

  set routing(GossipDemoRouting value) {
    if (value == _routing) return;
    _routing = value;
    _reset();
  }

  void _accountChanged(Account? account) {
    if (account?.pubkey == _pubkey) return;
    _pubkey = account?.pubkey;
    _reset();
  }

  void _reset() {
    result = null;
    relayList = null;
    _earlier.clear();
    discardPlan();
  }

  /// Runs one of the reads for [pubkey].
  Future<void> read(GossipDemoRead what, String pubkey) async {
    _earlier.clear();
    final run = _begin(switch (what) {
      GossipDemoRead.follows => 'Latest posts of the people you follow',
      GossipDemoRead.posts => 'Your posts',
      GossipDemoRead.mentions => 'Posts that mention you',
    });
    await _run(run, () async {
      final list = await _ndk.userRelayLists.getSingleUserRelayList(pubkey);
      if (!_isCurrent(run)) return Filter();
      relayList = list;
      _wantProfiles([pubkey]);
      if (what != GossipDemoRead.follows) {
        return Filter(
          kinds: what == GossipDemoRead.posts
              ? _feedKinds
              : const [Nip01Event.kTextNodeKind],
          authors: what == GossipDemoRead.posts ? [pubkey] : null,
          pTags: what == GossipDemoRead.mentions ? [pubkey] : null,
          limit: 30,
        );
      }
      final contacts = await _ndk.follows.getContactList(pubkey);
      final follows = contacts?.contacts.toList() ?? const [];
      if (follows.isEmpty) throw 'No follow list found.';
      return Filter(kinds: _feedKinds, authors: follows, limit: 50);
    });
  }

  /// Looks for replies to [note] in the inboxes of its author.
  ///
  /// Shows all of them. [goBack] returns to what is shown now.
  Future<void> readReplies(Nip01Event note) {
    if (result case final shown?) {
      _earlier.add((
        result: shown,
        relayList: relayList,
        filter: _filter,
        id: _listId,
      ));
      _listId = ++_lastListId;
    }
    _filter = GossipDemoFilter.all;
    return _run(
      _begin('Replies to a post'),
      () async => Filter(
        kinds: const [Nip01Event.kTextNodeKind],
        eTags: [note.id],
        limit: 50,
      ),
    );
  }

  GossipReadResult _begin(String title) {
    final run = result = GossipReadResult(title);
    relayList = null;
    _requestedProfiles.removeWhere((pubkey) => !_profiles.containsKey(pubkey));
    _originals.removeWhere((repostId, original) {
      final isMissing = original == null;
      if (isMissing) _requestedOriginals.remove(repostId);
      return isMissing;
    });
    _notify();
    return run;
  }

  bool _isCurrent(GossipReadResult run) => !_disposed && identical(result, run);

  void _changed(GossipReadResult run) {
    if (_isCurrent(run)) notifyListeners();
  }

  Future<void> _run(
    GossipReadResult run,
    Future<Filter> Function() filter,
  ) async {
    final routing = _routing == GossipDemoRouting.bootstrapOnly
        ? SimpleRoutingPolicy(defaultRelays: bootstrapRelays)
        : _gossip.requestRouting;
    final clock = Stopwatch()..start();
    StreamSubscription<Map<String, RelayRequestOutcome>>? outcomes;
    try {
      final asked = await filter();
      if (!_isCurrent(run)) return;
      clock.reset();
      final response = _ndk.requests.query(
        filter: asked,
        cacheRead: false,
        timeout: timeout,
        routingPolicy: _ObservedRouting(routing, (plan) {
          run._add(plan);
          _wantProfiles(run.people);
          _changed(run);
        }),
      );
      outcomes = response.relayOutcomesStream.listen((states) {
        run.outcomes = states;
        _changed(run);
      });
      await for (final event in response.stream) {
        run.events = [...run.events, event]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        if (run.events.length <= maxPosts && _isCurrent(run)) {
          _completeShownPosts();
        }
        _changed(run);
      }
      if (_isCurrent(run)) _completeShownPosts();
      run.outcomes = await response.relayOutcomesDone;
      final unlisted = <String>{};
      for (final pubkey in run.people) {
        final list = await _cache.loadUserRelayList(pubkey);
        if (list == null || list.relays.isEmpty) unlisted.add(pubkey);
      }
      run.withoutRelayList = unlisted;
    } catch (error) {
      run.error = error;
    } finally {
      await outcomes?.cancel();
      run.took = clock.elapsed;
      _changed(run);
    }
  }

  /// Makes [event] the one to reply or react to.
  void choose(Nip01Event event) {
    target = event;
    _wantProfiles(audienceOf(event).people);
    unawaited(_findRootAuthor(event));
    discardPlan();
  }

  /// Finds the event a `note1…` or `nevent1…` refers to and chooses it.
  Future<bool> chooseReference(String reference) async {
    final parsed = parseEventReference(reference);
    if (parsed == null) return false;
    final (id, hints) = parsed;
    final events = await _ndk.requests
        .query(
          filter: Filter(ids: [id]),
          hintedRelays: [...hints, ...bootstrapRelays],
          timeout: timeout,
        )
        .future;
    if (_disposed || events.isEmpty) return false;
    choose(events.first);
    return true;
  }

  /// Forgets the relays shown, after what is published was changed. A publish
  /// still running goes on, without showing its relays.
  void discardPlan() {
    _draft++;
    delivery = null;
    isPreview = true;
    publishError = null;
    _notify();
  }

  /// Asks the routing where the event would go, without sending it.
  Future<void> preview(GossipDemoAction action, String content) async {
    final author = account?.pubkey;
    if (author == null) return;
    discardPlan();
    final draft = _draft;
    try {
      final output = await _gossip.broadcastRouting
          .route(
            Stream.value(
              InitialBroadcastPlanningInput(
                broadcast: BroadcastDescriptor(
                  broadcastId: 'preview',
                  event: _build(author, action, content),
                  timeout: timeout,
                ),
                trace: RequestTrace(),
              ),
            ),
          )
          .first;
      if (_disposed || draft != _draft) return;
      if (output case BroadcastPlanProduced(:final plan)) {
        delivery = BroadcastDelivery(
          origin: plan.origin,
          targets: plan.targets.values.map(BroadcastTargetDelivery.new),
          skipped: plan.skipped,
          unresolvedRecipients: plan.unresolvedRecipients,
          leftOutRecipients: plan.leftOutRecipients,
          unresolvedReferences: plan.unresolvedReferences,
          isFinal: false,
        );
        _wantProfiles(delivery!.recipients.keys);
        unawaited(_loadInboxes(delivery!.recipients.keys));
      }
    } catch (error) {
      if (_disposed || draft != _draft) return;
      publishError = '$error';
    }
    _notify();
  }

  Nip01Event _build(String author, GossipDemoAction action, String content) =>
      Nip01Event(
        pubKey: author,
        kind: action == GossipDemoAction.reaction
            ? Reaction.kKind
            : Nip01Event.kTextNodeKind,
        tags: switch (action) {
          GossipDemoAction.reply => Reply.tagsFor(target!),
          GossipDemoAction.reaction => Reaction.tagsFor(target!),
          GossipDemoAction.note => const [],
        },
        content: content,
      );

  /// Signs and publishes, and keeps [delivery] up to date.
  Future<void> publish(GossipDemoAction action, String content) async {
    if (!canPublish || isPublishing) return;
    final draft = _draft;
    isPublishing = true;
    publishError = null;
    _notify();
    bool isCurrent() => !_disposed && draft == _draft;
    void show(BroadcastDelivery latest) {
      if (!isCurrent()) return;
      delivery = latest;
      isPreview = false;
      notifyListeners();
    }

    StreamSubscription<BroadcastDelivery>? updates;
    try {
      final broadcast = _ndk.broadcast;
      final response = switch (action) {
        GossipDemoAction.reply => broadcast.broadcastReply(
          event: target!,
          content: content,
        ),
        GossipDemoAction.reaction => broadcast.broadcastReaction(
          event: target!,
          reaction: content,
        ),
        GossipDemoAction.note => broadcast.broadcast(
          nostrEvent: _build(account!.pubkey, action, content),
        ),
      };
      updates = response.deliveryUpdates.listen(show);
      await response.broadcastDoneFuture;
      if (await response.deliveryDone case final last?) show(last);
    } catch (error) {
      if (isCurrent()) publishError = '$error';
    } finally {
      await updates?.cancel();
      if (!_disposed) {
        isPublishing = false;
        notifyListeners();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _profileTimer?.cancel();
    _originalsTimer?.cancel();
    unawaited(_accountChanges.cancel());
    super.dispose();
  }
}

/// Reports the plans another policy makes.
class _ObservedRouting extends RequestRoutingPolicy {
  _ObservedRouting(this._routing, this._onPlan);

  final RequestRoutingPolicy _routing;
  final void Function(ExecutionPlan plan) _onPlan;

  @override
  Stream<PlanningOutput> route(Stream<PlanningInput> inputs) =>
      _routing.route(inputs).map((output) {
        if (output is PlanProduced) _onPlan(output.plan);
        return output;
      });
}

final _hexId = RegExp(r'^[0-9a-f]{64}$');

String _withoutScheme(String text) {
  final trimmed = text.trim();
  return trimmed.startsWith('nostr:') ? trimmed.substring(6) : trimmed;
}

/// The event id and relay hints in a note, nevent or hex string.
(String id, List<String> relays)? parseEventReference(String text) {
  final value = _withoutScheme(text);
  try {
    final (id, relays) = switch (value) {
      _ when value.startsWith('nevent1') => switch (Nip19.decodeNevent(value)) {
        final nevent => (nevent.eventId, nevent.relays ?? const <String>[]),
      },
      _ when value.startsWith('note1') => (
        Nip19.decode(value),
        const <String>[],
      ),
      _ => (value.toLowerCase(), const <String>[]),
    };
    return _hexId.hasMatch(id) ? (id, relays) : null;
  } catch (_) {
    return null;
  }
}
