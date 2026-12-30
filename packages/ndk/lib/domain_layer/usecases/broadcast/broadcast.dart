import 'package:ndk/ndk.dart';

import 'package:ndk_core/shared/helpers/relay_helper.dart';

import '../../../shared/nips/nip09/deletion.dart';
import '../../../shared/nips/nip10/reply.dart';
import '../../../shared/nips/nip18/repost.dart';
import '../../../shared/nips/nip22/comment.dart';
import '../../../shared/nips/nip25/reactions.dart';
import 'broadcast_sender.dart';
import 'pending_broadcast_delivery.dart';

/// Public-facing broadcast facade. \
/// Delegates immediate sending to [BroadcastSender] and coordinates pending
/// delivery enrollment for specific-relay broadcasts. \
/// The retry path in [PendingBroadcastDelivery] calls [BroadcastSender] directly,
/// so it never re-enters this facade's enrollment logic.
class Broadcast {
  final BroadcastSender _sender;
  final Accounts _accounts;
  final EventStore _eventStore;
  final EventDeliveryStore _eventDeliveryStore;
  final PendingBroadcastDelivery? _pendingDelivery;
  final bool _retryRoutedBroadcasts;

  /// creates a new [Broadcast] facade instance
  ///
  Broadcast({
    required BroadcastSender broadcastSender,
    required this._accounts,
    required this._eventStore,
    required this._eventDeliveryStore,
    required PendingBroadcastDelivery this._pendingDelivery,
    this._retryRoutedBroadcasts = false,
  }) : _sender = broadcastSender;

  /// [throws] if the default signer and the custom signer are null \
  /// [returns] the signer that is not null, if both are provided returns [customSigner]
  EventSigner _checkSinger({EventSigner? customSigner}) {
    if (_accounts.isNotLoggedIn && customSigner == null) {
      throw "cannot broadcast without a signer!";
    }
    return customSigner ?? _accounts.getLoggedAccount()!.signer;
  }

  /// low level nostr broadcast using inbox/outbox (gossip) \
  /// [specificRelays] disables inbox/outbox (gossip) and broadcasts to the relays specified. Useful for NostrWalletConnect \
  /// [customSigner] if you want to use a different signer than the one from currently logged in user in [Accounts] \
  /// [considerDonePercent] the percentage (0.0, 1.0) of relays that need to respond with "OK" for the broadcast to be considered done (overrides the default value) \
  /// [timeout] the timeout for the broadcast (overrides the default timeout) \
  /// [saveToCache] whether to save the event to cache (overrides the default value from config) \
  /// [auth] which identity this broadcast may be attributed to on relays (NIP-42), see [AuthPolicy].
  /// Without it, a relay answering `auth-required` is answered as the event author, or as the
  /// logged-in account when no registered account matches. \
  /// [throws] [BroadcastAuthUnavailableException], before anything is sent, if [auth] requires
  /// an identity that cannot sign \
  /// [retryDelivery] whether this broadcast is persisted and retried until every relay acked it.
  /// `false` sends once and forgets: nothing is enrolled in pending delivery, so no delivery
  /// record is written and no retry happens, whatever the relays answer. Without
  /// [specificRelays] a broadcast is only enrolled when [NdkConfig.retryRoutedBroadcasts] is set. \
  /// [returns] a [NdkBroadcastResponse] object containing the result => success per relay
  NdkBroadcastResponse broadcast({
    required Nip01Event nostrEvent,
    Iterable<String>? specificRelays,
    EventSigner? customSigner,
    double? considerDonePercent,
    Duration? timeout,
    bool? saveToCache,
    AuthPolicy? auth,
    bool retryDelivery = true,
  }) => _broadcast(
    nostrEvent: nostrEvent,
    specificRelays: specificRelays,
    customSigner: customSigner,
    considerDonePercent: considerDonePercent,
    timeout: timeout,
    saveToCache: saveToCache,
    auth: auth,
    retryDelivery: retryDelivery,
  );

  NdkBroadcastResponse _broadcast({
    required Nip01Event nostrEvent,
    required Iterable<String>? specificRelays,
    required EventSigner? customSigner,
    double? considerDonePercent,
    Duration? timeout,
    bool? saveToCache,
    required AuthPolicy? auth,
    required bool retryDelivery,
    Iterable<Nip01Event> relatedEvents = const [],
  }) {
    // prep for pending delivery enrollment
    final cleanedSpecificRelays = specificRelays != null
        ? cleanRelayUrls(specificRelays.toList())
        : null;
    final signer = nostrEvent.sig == null
        ? _checkSinger(customSigner: customSigner)
        : null;

    // delegate immediate send to the sender
    final response = _sender.broadcast(
      nostrEvent: nostrEvent,
      specificRelays: specificRelays,
      customSigner: customSigner,
      considerDonePercent: considerDonePercent,
      timeout: timeout,
      saveToCache: saveToCache,
      auth: auth,
      relatedEvents: relatedEvents,
    );
    final responseDoneFuture = response.broadcastDoneFuture;

    // enroll in pending delivery for specific-relay broadcasts
    final pendingDelivery = _pendingDelivery;
    if (retryDelivery &&
        _retryRoutedBroadcasts &&
        pendingDelivery != null &&
        specificRelays == null) {
      return _followRouted(
        response,
        pendingDelivery,
        auth: auth,
        relatedEvents: relatedEvents,
      );
    }
    Future<void>? pendingEnrollment;
    if (retryDelivery &&
        pendingDelivery != null &&
        cleanedSpecificRelays != null &&
        cleanedSpecificRelays.isNotEmpty) {
      pendingEnrollment = pendingDelivery.enqueueSpecificRelayBroadcast(
        event: nostrEvent,
        relayUrls: cleanedSpecificRelays,
        requiresInteractiveSigning:
            signer != null && signer.requiresInteractiveSigning,
        auth: auth,
      );
    }

    if (pendingEnrollment == null) {
      return response;
    }

    final broadcastDoneFuture = responseDoneFuture.then((responses) async {
      try {
        await pendingEnrollment!;
        await pendingDelivery!.persistSpecificRelayBroadcastResult(
          nostrEvent,
          responses,
        );
      } catch (_) {}
      return responses;
    });
    return NdkBroadcastResponse(
      publishEvent: response.publishEvent,
      broadcastDoneStream: response.broadcastDone,
      broadcastDoneFuture: broadcastDoneFuture,
      deliveryUpdates: response.deliveryUpdates,
      deliveryDone: response.deliveryDone,
    );
  }

  /// [response], completing after its results are persisted. When it completes
  /// before every relay is accounted for, the rest is persisted later.
  NdkBroadcastResponse _followRouted(
    NdkBroadcastResponse response,
    PendingBroadcastDelivery pendingDelivery, {
    required AuthPolicy? auth,
    required Iterable<Nip01Event> relatedEvents,
  }) {
    var isOver = false;
    response.deliveryDone.then((_) => isOver = true).ignore();
    final persisted = pendingDelivery.followRoutedBroadcast(
      response,
      auth: auth,
      relatedEvents: relatedEvents.toList(),
    );
    final done = response.broadcastDoneFuture.then((responses) async {
      if (isOver) await persisted;
      return responses;
    })..ignore();
    return NdkBroadcastResponse(
      publishEvent: response.publishEvent,
      broadcastDoneStream: response.broadcastDone,
      broadcastDoneFuture: done,
      deliveryUpdates: response.deliveryUpdates,
      deliveryDone: response.deliveryDone,
    );
  }

  /// Returns the joined persisted local-first delivery state for one event id.
  ///
  /// This lets apps inspect events that may still exist only locally after a
  /// restart, including the last persisted per-relay outcome.
  Future<EventDeliverySnapshot?> loadEventDelivery(String eventId) async {
    final record = await _eventDeliveryStore.loadEventDeliveryRecord(eventId);
    if (record == null) {
      return null;
    }

    return _loadSnapshotForRecord(record);
  }

  /// Lists persisted delivery items.
  ///
  /// By default this returns only events that are not fully delivered yet.
  Future<List<EventDeliverySnapshot>> loadDeliveries({
    bool pendingOnly = true,
    EventDeliveryStatus? status,
    int? limit,
  }) async {
    final records = await _eventDeliveryStore.loadEventDeliveryRecords(
      status: status,
      limit: limit,
    );
    records.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final snapshots = <EventDeliverySnapshot>[];
    for (final record in records) {
      if (pendingOnly && record.status == EventDeliveryStatus.delivered) {
        continue;
      }
      snapshots.add(await _loadSnapshotForRecord(record));
    }

    return snapshots;
  }

  /// Convenience alias for app UIs that want items still pending broadcast.
  Future<List<EventDeliverySnapshot>> loadPendingDeliveries({int? limit}) {
    return loadDeliveries(pendingOnly: true, limit: limit);
  }

  Future<EventDeliverySnapshot> _loadSnapshotForRecord(
    EventDeliveryRecord record,
  ) async {
    final event = await _eventStore.loadEvent(record.eventId);
    final relayTargets = await _eventDeliveryStore.loadRelayDeliveryTargets(
      eventId: record.eventId,
    );
    relayTargets.sort((a, b) => a.relayUrl.compareTo(b.relayUrl));

    return EventDeliverySnapshot(
      event: event,
      record: record,
      relayTargets: relayTargets,
    );
  }

  /// **********************************************************************************************************
  /// convenience methods
  /// **********************************************************************************************************

  /// broadcast a reaction to an event (NIP-25) \
  /// [event] the event you want to react to. Tags its author, kind and, for addressable
  /// events, its coordinate, so the reaction can reach the author's inbox relays \
  /// [eventId] id of the event you want to react to, when the event itself is not available.
  /// Tags only the id, so the reaction is not routed to the author. Prefer [event] \
  /// [relayHint] a relay where [event] can be found. It is published in the reaction, so never
  /// pass a URL with a secret in its path. Ignored when it is not a valid relay URL or has a
  /// query or fragment \
  /// [customRelays] relay URLs to send the reaction to specific relays \
  /// [reaction] the reaction, default + (like) can be 🤔 (emoji) \
  /// [throws] [ArgumentError] unless exactly one of [event] and [eventId] is provided, or if
  /// [relayHint] is provided without [event] \
  /// [auth] which identity this reaction may be attributed to on relays (NIP-42), see [AuthPolicy]
  /// [retryDelivery] `false` to send once and forget, see [broadcast]
  NdkBroadcastResponse broadcastReaction({
    Nip01Event? event,
    String? eventId,
    String? relayHint,
    Iterable<String>? customRelays,
    String reaction = "+",
    AuthPolicy? auth,
    bool retryDelivery = true,
  }) {
    final List<List<String>> tags;
    if (event != null && eventId == null) {
      tags = Reaction.tagsFor(event, relayHint: relayHint);
    } else if (eventId != null && event == null && relayHint == null) {
      tags = [
        ["e", eventId],
      ];
    } else {
      throw ArgumentError(
        "Provide either event, optionally with relayHint, or eventId.",
      );
    }

    return _broadcastBuilt(
      kind: Reaction.kKind,
      tags: tags,
      content: reaction,
      customRelays: customRelays,
      auth: auth,
      retryDelivery: retryDelivery,
    );
  }

  /// broadcast a reply to a text note (NIP-10) \
  /// [event] the kind 1 note you reply to. Its thread root is kept, and its author, the known
  /// root author and the participants it lists are tagged, so the reply can reach their inbox
  /// relays. Participants are cut to 32, the first listed stay. Use [broadcastComment] for other
  /// kinds \
  /// [mentions] hex public keys the content mentions, tagged so the event reaches them \
  /// [relayHint] a relay where [event] can be found. It is published, so never pass a URL with a
  /// secret in its path. Ignored when it is not a valid relay URL or has a query or fragment \
  /// [customRelays] sends it to these relays only \
  /// [auth] which identity it may be attributed to on relays (NIP-42), see [AuthPolicy] \
  /// [retryDelivery] `false` to send once and forget, see [broadcast] \
  /// [throws] [ArgumentError] if [event] is not a kind 1 note or a mention is not a hex public key
  NdkBroadcastResponse broadcastReply({
    required Nip01Event event,
    required String content,
    Iterable<String> mentions = const [],
    String? relayHint,
    Iterable<String>? customRelays,
    AuthPolicy? auth,
    bool retryDelivery = true,
  }) => _broadcastBuilt(
    kind: Nip01Event.kTextNodeKind,
    tags: Reply.tagsFor(event, relayHint: relayHint, mentions: mentions),
    content: content,
    customRelays: customRelays,
    auth: auth,
    retryDelivery: retryDelivery,
  );

  /// broadcast a comment on an event (NIP-22) \
  /// [event] what you comment on. When it is itself a comment, its root is kept. Use
  /// [broadcastReply] for kind 1 notes \
  /// [mentions] hex public keys the content mentions, tagged so the event reaches them \
  /// [relayHint] a relay where [event] can be found. It is published, so never pass a URL with a
  /// secret in its path. Ignored when it is not a valid relay URL or has a query or fragment \
  /// [customRelays] sends it to these relays only \
  /// [auth] which identity it may be attributed to on relays (NIP-42), see [AuthPolicy] \
  /// [retryDelivery] `false` to send once and forget, see [broadcast] \
  /// [throws] [ArgumentError] if a mention is not a hex public key \
  /// [throws] [UnreferenceableEventException] if [event] is a comment that names no valid root
  NdkBroadcastResponse broadcastComment({
    required Nip01Event event,
    required String content,
    Iterable<String> mentions = const [],
    String? relayHint,
    Iterable<String>? customRelays,
    AuthPolicy? auth,
    bool retryDelivery = true,
  }) => _broadcastBuilt(
    kind: Comment.kKind,
    tags: Comment.tagsFor(event, relayHint: relayHint, mentions: mentions),
    content: content,
    customRelays: customRelays,
    auth: auth,
    retryDelivery: retryDelivery,
  );

  /// broadcast a text note that quotes an event (NIP-18) \
  /// [event] what you quote. Its author is tagged, so the quote can reach their inbox relays \
  /// [content] the note. Cite [event] in it with a `nostr:` URI (NIP-21), nothing is added \
  /// [mentions] hex public keys the content mentions, tagged so the event reaches them \
  /// [relayHint] a relay where [event] can be found. It is published, so never pass a URL with a
  /// secret in its path. Ignored when it is not a valid relay URL or has a query or fragment \
  /// [customRelays] sends it to these relays only \
  /// [auth] which identity it may be attributed to on relays (NIP-42), see [AuthPolicy] \
  /// [retryDelivery] `false` to send once and forget, see [broadcast] \
  /// [throws] [ArgumentError] if a mention is not a hex public key
  NdkBroadcastResponse broadcastQuote({
    required Nip01Event event,
    required String content,
    Iterable<String> mentions = const [],
    String? relayHint,
    Iterable<String>? customRelays,
    AuthPolicy? auth,
    bool retryDelivery = true,
  }) => _broadcastBuilt(
    kind: Nip01Event.kTextNodeKind,
    tags: Quote.tagsFor(event, relayHint: relayHint, mentions: mentions),
    content: content,
    customRelays: customRelays,
    auth: auth,
    retryDelivery: retryDelivery,
  );

  /// broadcast a repost of an event (NIP-18), kind 6 for a text note and 16 otherwise \
  /// [event] what you repost. It is embedded unless it is protected (NIP-70) or too large \
  /// [relayHint] the relay where [event] can be fetched, required by NIP-18. It is published, so
  /// never pass a URL with a secret in its path \
  /// [customRelays] sends it to these relays only \
  /// [auth] which identity it may be attributed to on relays (NIP-42), see [AuthPolicy] \
  /// [retryDelivery] `false` to send once and forget, see [broadcast] \
  /// [throws] [ArgumentError] if [relayHint] is not a valid relay URL or has a query or fragment \
  /// [throws] [UnreferenceableEventException] if [event] is not signed, or can neither be embedded
  /// nor named by its coordinate
  NdkBroadcastResponse broadcastRepost({
    required Nip01Event event,
    required String relayHint,
    Iterable<String>? customRelays,
    AuthPolicy? auth,
    bool retryDelivery = true,
  }) => _broadcastBuilt(
    kind: Repost.kindFor(event),
    tags: Repost.tagsFor(event, relayHint: relayHint),
    content: Repost.contentFor(event),
    customRelays: customRelays,
    auth: auth,
    retryDelivery: retryDelivery,
  );

  NdkBroadcastResponse _broadcastBuilt({
    required int kind,
    required List<List<String>> tags,
    required String content,
    required Iterable<String>? customRelays,
    required AuthPolicy? auth,
    required bool retryDelivery,
  }) => broadcast(
    nostrEvent: Nip01Event(
      pubKey: _checkSinger().getPublicKey(),
      kind: kind,
      tags: tags,
      content: content,
    ),
    specificRelays: customRelays,
    auth: auth,
    retryDelivery: retryDelivery,
  );

  /// Request a deletion of an event (NIP-09 compliant).
  ///
  /// **New API recommended:**
  /// - [event] single event to delete → generates `e` + `k` tags
  /// - [events] multiple events to delete → generates `e` + `k` tags
  /// - [eventAndAllVersions] event to delete including all versions → generates `e` + `a` + `k` tags
  /// - [eventsAndAllVersions] events to delete including all versions → generates `e` + `a` + `k` tags
  ///
  /// **Legacy API without `k` tag:**
  /// - [eventId] event ID to delete → generates only `e` tag
  /// - [eventIds] event IDs to delete → generates only `e` tags
  ///
  /// [customRelays] relay URLs to send the deletion request to specific relays
  /// [customSigner] if you want to use a different signer than the default specified in [NdkConfig]
  /// [reason] reason for deletion (content of the deletion event)
  /// [auth] which identity this deletion may be attributed to on relays (NIP-42), see [AuthPolicy]
  /// [retryDelivery] `false` to send once and forget, see [broadcast]
  NdkBroadcastResponse broadcastDeletion({
    // New API (NIP-09 compliant)
    Nip01Event? event,
    List<Nip01Event>? events,
    Nip01Event? eventAndAllVersions,
    List<Nip01Event>? eventsAndAllVersions,
    // Legacy API (backward compatible, without "k" tag)
    String? eventId,
    List<String>? eventIds,
    // Common parameters
    Iterable<String>? customRelays,
    EventSigner? customSigner,
    String reason = "delete",
    AuthPolicy? auth,
    bool retryDelivery = true,
  }) {
    final EventSigner mySigner = _checkSinger(customSigner: customSigner);

    // Collect all events from new API
    List<Nip01Event> allEvents = [];
    if (event != null) {
      allEvents.add(event);
    }
    if (events != null) {
      allEvents.addAll(events);
    }

    List<Nip01Event> allEventsAndAllVersions = [];
    if (eventAndAllVersions != null) {
      allEventsAndAllVersions.add(eventAndAllVersions);
    }
    if (eventsAndAllVersions != null) {
      allEventsAndAllVersions.addAll(eventsAndAllVersions);
    }

    // Collect all IDs from legacy API
    List<String> allEventIds = [];
    if (eventId != null) {
      allEventIds.add(eventId);
    }
    if (eventIds != null) {
      allEventIds.addAll(eventIds);
    }

    // Validate that at least one parameter is provided
    if (allEvents.isEmpty &&
        allEventsAndAllVersions.isEmpty &&
        allEventIds.isEmpty) {
      throw ArgumentError(
        "At least one event or eventId must be provided for deletion.",
      );
    }

    // Build tags
    List<List<String>> tags = [];
    Set<int> kinds = {};
    Set<String> idsToRemoveFromCache = {};

    // 1. Events from new API → e + k tags
    for (final e in allEvents) {
      tags.add(["e", e.id]);
      kinds.add(e.kind);
      idsToRemoveFromCache.add(e.id);
    }

    // 2. Events with all versions → e + a + k tags
    for (final e in allEventsAndAllVersions) {
      tags.add(["e", e.id]);
      kinds.add(e.kind);

      // Generate "a" tag to delete all versions of this kind from this pubkey
      // Works for replaceable events (NIP-09) and as extension for regular events
      final dTag = e.getDtag();
      tags.add(["a", "${e.kind}:${e.pubKey}:${dTag ?? ''}"]);
    }

    // 3. Event IDs from legacy API → e tags only (no k tag)
    for (final id in allEventIds) {
      tags.add(["e", id]);
      idsToRemoveFromCache.add(id);
    }

    // 4. Add "k" tags for each unique kind (only from new API events)
    for (final k in kinds) {
      tags.add(["k", k.toString()]);
    }

    Nip01Event deletionEvent = Nip01Event(
      pubKey: mySigner.getPublicKey(),
      kind: Deletion.kKind,
      tags: tags,
      content: reason,
      createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );

    // Remove events from cache
    if (idsToRemoveFromCache.isNotEmpty) {
      _eventStore.removeEvents(ids: idsToRemoveFromCache.toList());
    }

    // Remove all versions from cache for eventAndAllVersions
    for (final e in allEventsAndAllVersions) {
      final dTag = e.getDtag();
      _eventStore.removeEvents(
        pubKeys: [e.pubKey],
        kinds: [e.kind],
        tags: dTag != null
            ? {
                'd': [dTag],
              }
            : null,
      );
    }

    return _broadcast(
      nostrEvent: deletionEvent,
      specificRelays: customRelays,
      customSigner: mySigner,
      auth: auth,
      retryDelivery: retryDelivery,
      relatedEvents: [...allEvents, ...allEventsAndAllVersions],
    );
  }
}
