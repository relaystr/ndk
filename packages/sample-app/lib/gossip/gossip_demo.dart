// The gossip API is what this shows, and may still change.
// ignore_for_file: experimental_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk/shared/nips/nip10/reply.dart';
import 'package:ndk/shared/nips/nip18/repost.dart';
import 'package:ndk/shared/nips/nip25/reactions.dart';

import '../network/network_settings.dart';
import 'reply_audience.dart';
import 'reposted.dart';

/// What is read.
enum GossipDemoRead { follows, posts, mentions }

/// Which of the loaded posts are shown: those that start a thread, reposts
/// included, or those that answer another one.
enum GossipDemoFilter { threads, conversations }

/// What is published.
enum GossipDemoAction { reply, reaction, note }

/// One request and the relays it was sent to.
class GossipReadResult {
  GossipReadResult(
    this.title, {
    this.wanted = 'posts',
    this.isFiltered = false,
  });

  /// what was asked for
  final String title;

  /// what the relays were searched for
  final String wanted;

  /// whether only the posts that pass [GossipDemo.filter] are shown
  final bool isFiltered;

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

/// What was shown before one of its posts was opened.
typedef _EarlierList = ({GossipReadResult? result, Nip01Event? target, int id});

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

  /// How many inboxes of one person are searched. All that events are sent to,
  /// as other applications may have used only some of them.
  static const _inboxCoverage = NetworkSettings.maxInboxes;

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
  GossipDemoFilter _filter = GossipDemoFilter.threads;
  final List<_EarlierList> _earlier = [];
  int _listId = 0;
  int _lastListId = 0;
  bool _disposed = false;

  final Map<String, Metadata> _profiles = {};
  final Set<String> _wantedProfiles = {};
  final Set<String> _requestedProfiles = {};
  Timer? _profileTimer;

  /// notes that others repost or answer by their id, null if not found
  final Map<String, Nip01Event?> _notes = {};
  final Set<String> _requestedNotes = {};
  final Set<String> _checkedReposts = {};

  /// ids of notes to load, with who may have written them
  final Map<String, Iterable<String>> _wantedNotes = {};
  Timer? _notesTimer;

  final Map<String, ReplyAudience> _audiences = {};
  final Map<String, List<String>> _inboxes = {};

  CacheManager get _cache => _ndk.config.cache;
  List<String> get bootstrapRelays => _ndk.config.bootstrapRelays;
  Account? get account => _ndk.accounts.getLoggedAccount();

  /// Tells the lists that [goBack] moves between apart.
  int get listId => _listId;

  /// How many lists [goBack] can return to.
  int get earlierLists => _earlier.length;

  /// Shows the list again from which [openPost] was called.
  void goBack() {
    if (_earlier.isEmpty) return;
    final earlier = _earlier.removeLast();
    result = earlier.result;
    _listId = earlier.id;
    _completeShownPosts();
    if (earlier.target case final target?) {
      choose(target);
    } else {
      target = null;
      discardPlan();
    }
  }

  GossipDemoFilter get filter => _filter;

  set filter(GossipDemoFilter value) {
    if (value == _filter) return;
    _filter = value;
    _completeShownPosts();
    _notify();
  }

  /// The loaded posts, newest first, at most [maxPosts]. Of posts by the account
  /// or the people it follows only those that pass the [filter].
  List<Nip01Event> get shownPosts => [
    ...?result?.events
        .where(
          (post) =>
              !result!.isFiltered ||
              isReply(post) == (_filter == GossipDemoFilter.conversations),
        )
        .take(maxPosts),
  ];

  /// Whether [post] answers another one. Quoting or mentioning one is no reply.
  bool isReply(Nip01Event post) => audienceOf(post).rootId != null;

  /// the latest request
  GossipReadResult? result;

  /// the post that is open, which can be replied and reacted to
  Nip01Event? target;

  /// Where the event would go, or went. See [isPreview].
  BroadcastDelivery? delivery;

  /// whether nothing has been sent yet
  bool isPreview = true;

  bool isPublishing = false;
  String? publishError;
  int _draft = 0;

  bool get canPublish => account?.signer.canSign() ?? false;

  /// The profile of [pubkey], null until it is known.
  Metadata? profileOf(String pubkey) => _profiles[pubkey];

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
  Nip01Event? originalOf(Nip01Event repost) => _notes[repostedId(repost)];

  /// Whether the note that [repost] passes on was looked for in vain.
  bool isOriginalMissing(Nip01Event repost) => _isMissing(repostedId(repost));

  /// The post that [post] answers, null while or as long as it is not found.
  Nip01Event? parentOf(Nip01Event post) => _notes[parentIn(post)?.id];

  /// Whether the post that [post] answers was looked for in vain.
  bool isParentMissing(Nip01Event post) => _isMissing(parentIn(post)?.id);

  bool _isMissing(String? id) =>
      id == null || _notes.containsKey(id) && _notes[id] == null;

  /// Loads the names, and the reposted and answered notes, that the shown posts
  /// need.
  void _completeShownPosts() {
    final people = <String>{};
    for (final post in {?target, ...shownPosts}) {
      people.addAll(_peopleOf(post));
      final note = isRepost(post) ? originalOf(post) : post;
      if (note == null) {
        if (_checkedReposts.add(post.id)) unawaited(_loadOriginal(post));
        continue;
      }
      people.addAll(_peopleOf(note));
      if (parentIn(note) case (:final id, :final author)?) {
        if (_notes[id] case final parent?) people.add(parent.pubKey);
        _wantNote(
          id,
          author == null
              ? [...taggedIn(note).take(_maxTaggedProfiles), note.pubKey]
              : [author],
        );
      }
    }
    _wantProfiles(people);
  }

  static Iterable<String> _peopleOf(Nip01Event post) => [
    post.pubKey,
    ...taggedIn(post).take(_maxTaggedProfiles),
  ];

  /// Takes the note embedded in [repost], or asks relays for it.
  ///
  /// An embedded one is cached, as the routing looks there for who wrote a note
  /// to find the replies to it.
  Future<void> _loadOriginal(Nip01Event repost) async {
    final embedded = embeddedIn(repost);
    if (embedded != null && await _isAuthentic(embedded)) {
      try {
        await _cache.saveEvent(embedded);
      } catch (_) {}
      _showNotes({embedded.id: embedded});
      return;
    }
    if (repostedId(repost) case final id?) {
      _wantNote(id, [?repostedAuthor(repost)]);
    }
  }

  /// Loads the note with [id] together with others wanted shortly after.
  void _wantNote(String id, Iterable<String> possibleAuthors) {
    if (_disposed || _notes.containsKey(id) || !_requestedNotes.add(id)) return;
    _wantedNotes[id] = possibleAuthors;
    _notesTimer ??= Timer(const Duration(milliseconds: 200), _fetchNotes);
  }

  Future<bool> _isAuthentic(Nip01Event event) async {
    try {
      return await _ndk.config.eventVerifier.verify(event);
    } catch (_) {
      return false;
    }
  }

  /// Looks for the wanted notes in the outboxes of who may have written them,
  /// and for the rest on the bootstrap relays.
  Future<void> _fetchNotes() async {
    _notesTimer = null;
    final wanted = {..._wantedNotes};
    _wantedNotes.clear();
    final missing = wanted.keys.toSet();
    void show(List<Nip01Event> notes) {
      _showNotes({
        for (final note in notes)
          if (missing.remove(note.id)) note.id: note,
      });
    }

    final authors = {for (final possible in wanted.values) ...possible};
    if (authors.isNotEmpty) {
      show(await _loadNotes(missing, authors: authors));
    }
    if (_disposed) return;
    if (missing.isNotEmpty) show(await _loadNotes(missing));
    _showNotes({for (final id in missing) id: null});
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

  void _showNotes(Map<String, Nip01Event?> notes) {
    if (_disposed || notes.isEmpty) return;
    for (final MapEntry(key: id, value: note) in notes.entries) {
      if (note != null || _notes[id] == null) _notes[id] = note;
    }
    _completeShownPosts();
    if (target case final target?) unawaited(_findRootAuthor(target));
    _notify();
  }

  /// Looks in the cache for who started the thread of [post], as NDK does.
  Future<void> _findRootAuthor(Nip01Event post) async {
    final audience = audienceOf(post);
    if (!audience.isRootAuthorUnknown) return;
    final root =
        _notes[audience.rootId] ?? await _cache.loadEvent(audience.rootId!);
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

  void _accountChanged(Account? account) {
    if (account?.pubkey == _pubkey) return;
    _pubkey = account?.pubkey;
    _reset();
  }

  void _reset() {
    result = null;
    target = null;
    _earlier.clear();
    discardPlan();
  }

  /// Runs one of the reads for [pubkey].
  Future<void> read(GossipDemoRead what, String pubkey) async {
    _earlier.clear();
    target = null;
    final isMentions = what == GossipDemoRead.mentions;
    final run = _begin(
      GossipReadResult(
        switch (what) {
          GossipDemoRead.follows => 'Latest posts of the people you follow',
          GossipDemoRead.posts => 'Your posts',
          GossipDemoRead.mentions => 'Posts that mention you',
        },
        wanted: isMentions ? 'mentions' : 'posts',
        isFiltered: !isMentions,
      ),
    );
    await _run(run, coverage: isMentions ? _inboxCoverage : null, () async {
      if (what != GossipDemoRead.follows) {
        return Filter(
          kinds: _feedKinds,
          authors: what == GossipDemoRead.posts ? [pubkey] : null,
          pTags: isMentions ? [pubkey] : null,
          limit: 30,
        );
      }
      final contacts = await _ndk.follows.getContactList(pubkey);
      final follows = contacts?.contacts.toList() ?? const [];
      if (follows.isEmpty) throw 'No follow list found.';
      return Filter(kinds: _feedKinds, authors: follows, limit: 50);
    });
  }

  /// Opens [post] and looks for replies to it in the inboxes of its author.
  ///
  /// Shows all of them. [goBack] returns to what is shown now.
  Future<void> openPost(Nip01Event post) {
    _earlier.add((result: result, target: target, id: _listId));
    _listId = ++_lastListId;
    choose(post);
    return _run(
      _begin(GossipReadResult('Replies', wanted: 'replies')),
      coverage: _inboxCoverage,
      () async => Filter(
        kinds: const [Nip01Event.kTextNodeKind],
        eTags: [post.id],
        limit: 50,
      ),
    );
  }

  GossipReadResult _begin(GossipReadResult run) {
    result = run;
    _requestedProfiles.removeWhere((pubkey) => !_profiles.containsKey(pubkey));
    _checkedReposts.clear();
    _notes.removeWhere((id, note) {
      final isMissing = note == null;
      if (isMissing) _requestedNotes.remove(id);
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
    Future<Filter> Function() filter, {
    int? coverage,
  }) async {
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
        desiredCoverage: coverage,
        routingPolicy: _ObservedRouting(_gossip.requestRouting, (plan) {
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
    _completeShownPosts();
    unawaited(_findRootAuthor(event));
    discardPlan();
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
  ///
  /// Returns false if that failed or every relay refused the event.
  Future<bool> publish(GossipDemoAction action, String content) async {
    if (!canPublish || isPublishing) return false;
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
      final last = await response.deliveryDone;
      if (last == null) return true;
      show(last);
      return last.targets.isEmpty || !last.targets.every(_isRefused);
    } catch (error) {
      if (isCurrent()) publishError = '$error';
      return false;
    } finally {
      await updates?.cancel();
      if (!_disposed) {
        isPublishing = false;
        notifyListeners();
      }
    }
  }

  static bool _isRefused(BroadcastTargetDelivery target) =>
      switch (target.outcome?.status) {
        RelayPublishStatus.rejected || RelayPublishStatus.authRefused => true,
        _ => false,
      };

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _profileTimer?.cancel();
    _notesTimer?.cancel();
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
