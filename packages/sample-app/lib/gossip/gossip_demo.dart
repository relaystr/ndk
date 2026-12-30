// The gossip API is what this shows, and may still change.
// ignore_for_file: experimental_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk/shared/nips/nip10/reply.dart';
import 'package:ndk/shared/nips/nip25/reactions.dart';

import 'reply_audience.dart';

/// How the relays of a request are chosen.
enum GossipDemoRouting {
  /// anew for each request
  dynamic,

  /// kept between requests until they fail or get old
  precomputed,

  /// without gossip, to compare with
  bootstrapOnly,
}

/// What is read.
enum GossipDemoRead { follows, posts, mentions }

/// Which of the loaded posts are shown.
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
/// It has its own [Ndk] and in-memory cache, so the relays of the rest of the
/// app do not influence what it shows.
class GossipDemo extends ChangeNotifier {
  GossipDemo({
    required this.eventVerifier,
    this.bootstrapRelays = const ['wss://relay.damus.io', 'wss://nos.lol'],
    this.discoveryRelays = const [
      'wss://purplepag.es',
      'wss://relay.damus.io',
      'wss://nos.lol',
    ],
    this.timeout = const Duration(seconds: 10),
    this.allowLocalRelays = false,
    this._account,
  }) {
    _open();
  }

  static const _maxNameLength = 40;

  /// how many inboxes of each person an event is sent to
  static const maxInboxes = 5;

  /// how many posts are shown
  static const maxPosts = 50;

  /// how many people tagged in a listed post have their profiles loaded
  static const _maxTaggedProfiles = 9;

  final EventVerifier eventVerifier;
  final List<String> bootstrapRelays;
  final List<String> discoveryRelays;
  final Duration timeout;

  /// whether relay lists may name relays on this device
  final bool allowLocalRelays;

  final _cache = MemCacheManager();
  late Ndk _ndk;
  late Gossip _gossip;
  Account? _account;
  GossipDemoRouting _routing = GossipDemoRouting.dynamic;
  GossipDemoFilter _filter = GossipDemoFilter.all;
  final List<_EarlierList> _earlier = [];
  int _listId = 0;
  int _lastListId = 0;
  bool _useSuggestedRelays = false;
  bool _disposed = false;

  final Map<String, Metadata> _profiles = {};
  final Set<String> _wantedProfiles = {};
  final Set<String> _requestedProfiles = {};
  Timer? _profileTimer;

  final Map<String, ReplyAudience> _audiences = {};
  final Map<String, List<String>> _inboxes = {};

  Account? get account => _account;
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
    _nameShownPosts();
    _notify();
  }

  GossipDemoFilter get filter => _filter;

  set filter(GossipDemoFilter value) {
    if (value == _filter) return;
    _filter = value;
    _nameShownPosts();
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

  /// Whether to publish to relays that tags suggest, for people without a relay
  /// list.
  bool get useSuggestedRelays => _useSuggestedRelays;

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

  bool get canPublish => _account?.signer.canSign() ?? false;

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

  void _nameShownPosts() => _wantProfiles({
    for (final post in shownPosts) ...[
      post.pubKey,
      ...taggedIn(post).take(_maxTaggedProfiles),
    ],
  });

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

  void _open() {
    final gossip = _gossip = Gossip(
      discoveryRelays: discoveryRelays,
      maxInboxRelays: maxInboxes,
      allowLocalRelays: allowLocalRelays,
      useInferredRelays: _useSuggestedRelays,
      strategy: _routing == GossipDemoRouting.precomputed
          ? PrecomputedStrategy()
          : const DynamicStrategy(),
    );
    final ndk = _ndk = Ndk(
      NdkConfig(
        eventVerifier: eventVerifier,
        cache: _cache,
        bootstrapRelays: bootstrapRelays,
        logLevel: Logger.logLevels.info,
        useRequestPipeline: true,
        useBroadcastPipeline: true,
        requestRoutingPolicy: gossip.requestRouting,
        broadcastRoutingPolicy: gossip.broadcastRouting,
      ),
    );
    final account = _account;
    if (account == null) return;
    if (account.signer.canSign()) {
      ndk.accounts.loginExternalSigner(signer: account.signer);
    } else {
      ndk.accounts.loginPublicKey(pubkey: account.pubkey);
    }
  }

  void _reopen({bool keepResult = false}) {
    unawaited(_ndk.destroy());
    if (!keepResult) {
      result = null;
      relayList = null;
      _earlier.clear();
    }
    _open();
    discardPlan();
  }

  set routing(GossipDemoRouting value) {
    if (value == _routing) return;
    _routing = value;
    _reopen();
  }

  set useSuggestedRelays(bool value) {
    if (value == _useSuggestedRelays) return;
    _useSuggestedRelays = value;
    _reopen(keepResult: result?.isDone ?? false);
  }

  set account(Account? value) {
    if (value?.pubkey == _account?.pubkey) return;
    _account = value;
    _reopen();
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
          kinds: const [Nip01Event.kTextNodeKind],
          authors: what == GossipDemoRead.posts ? [pubkey] : null,
          pTags: what == GossipDemoRead.mentions ? [pubkey] : null,
          limit: 30,
        );
      }
      final contacts = await _ndk.follows.getContactList(pubkey);
      final follows = contacts?.contacts.toList() ?? const [];
      if (follows.isEmpty) throw 'No follow list found.';
      return Filter(
        kinds: const [Nip01Event.kTextNodeKind],
        authors: follows,
        limit: 50,
      );
    });
  }

  /// Looks for replies to [note] in the inboxes of its author.
  ///
  /// [goBack] returns to what is shown now.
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
    if (_filter == GossipDemoFilter.roots) _filter = GossipDemoFilter.all;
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
    final ndk = _ndk;
    final routing = _routing == GossipDemoRouting.bootstrapOnly
        ? SimpleRoutingPolicy(defaultRelays: bootstrapRelays)
        : _gossip.requestRouting;
    final clock = Stopwatch()..start();
    StreamSubscription<Map<String, RelayRequestOutcome>>? outcomes;
    try {
      final asked = await filter();
      if (!_isCurrent(run)) return;
      clock.reset();
      final response = ndk.requests.query(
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
        if (run.events.length <= maxPosts && _isCurrent(run)) _nameShownPosts();
        _changed(run);
      }
      if (_isCurrent(run)) _nameShownPosts();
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

  /// Forgets the relays shown, after what is published was changed.
  void discardPlan() {
    _draft++;
    delivery = null;
    isPreview = true;
    isPublishing = false;
    publishError = null;
    _notify();
  }

  /// Asks the routing where the event would go, without sending it.
  Future<void> preview(GossipDemoAction action, String content) async {
    final author = _account?.pubkey;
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
          nostrEvent: _build(_account!.pubkey, action, content),
        ),
      };
      updates = response.deliveryUpdates.listen(show);
      await response.broadcastDoneFuture;
      if (await response.deliveryDone case final last?) show(last);
    } catch (error) {
      if (isCurrent()) publishError = '$error';
    } finally {
      await updates?.cancel();
      if (isCurrent()) {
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
    unawaited(_ndk.destroy());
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
