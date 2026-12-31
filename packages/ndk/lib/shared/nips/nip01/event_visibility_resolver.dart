import '../../../domain_layer/entities/event_cache_records.dart';
import '../../../domain_layer/entities/hidden_event.dart';

import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

import '../nip09/deletion.dart';

import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

/// Raw cache read used by [EventVisibilityResolver].
///
/// Implementations must apply the given filters and nothing else: no visibility
/// rules, no implicit limit.
typedef RawEventLoader = Future<List<Nip01Event>> Function({
  List<String>? ids,
  List<String>? pubKeys,
  List<int>? kinds,
  Map<String, List<String>>? tags,
  int? since,
  int? until,
  String? search,
  int? limit,
});

/// Decides which cached events are visible, and why the others are not.
///
/// Visibility cannot be decided from a query result alone: the winner of a
/// conflict domain and the NIP-09 deletion that covers an event can both sit
/// outside it. Grouping only what a filter returned makes an old version look
/// current whenever the filter excluded its successor, for example a read by
/// event id. The resolver fetches only the candidates' conflict domains and
/// their authors' deletions, then classifies the candidates against that context.
class EventVisibilityResolver {
  /// Maximum authors per context read, keeping each query scoped without
  /// creating an excessively large `inList`.
  static const _authorBatchSize = 100;
  static const _tagBatchSize = 100;

  final RawEventLoader _loadRawEvents;

  EventVisibilityResolver(this._loadRawEvents);

  /// Keeps the candidates that are currently visible, in the given order.
  Future<List<Nip01Event>> filterVisible(
    List<Nip01Event> candidates, {
    int? now,
  }) async {
    if (candidates.isEmpty) return <Nip01Event>[];
    final currentTime = now ?? Nip01Event.secondsSinceEpoch();
    final state = await _resolveState(candidates, currentTime);

    final visible = <Nip01Event>[];
    for (final event in candidates) {
      final record = state[event.id];
      if (record != null && hiddenReasons(record, currentTime).isNotEmpty) {
        continue;
      }
      visible.add(event);
    }
    return visible;
  }

  /// Implements `EventStore.loadHiddenEvents` on top of a raw loader.
  Future<List<HiddenEvent>> loadHiddenEvents({
    List<String>? ids,
    List<String>? pubKeys,
    List<int>? kinds,
    List<String>? coordinates,
    Map<String, List<String>>? tags,
    int? since,
    int? until,
    String? search,
    int? limit,
    Set<HiddenEventReason> reasons = kAllHiddenEventReasons,
    int? now,
  }) async {
    if (reasons.isEmpty) return <HiddenEvent>[];

    Set<String>? wantedConflictKeys;
    var queryPubKeys = pubKeys;
    var queryKinds = kinds;

    if (coordinates != null) {
      wantedConflictKeys = {};
      final coordinateAuthors = <String>{};
      final coordinateKinds = <int>{};
      for (final coordinate in coordinates) {
        final key = EventCacheStateRecord.normalizeConflictKey(coordinate);
        if (key == null) continue;
        wantedConflictKeys.add(key);
        final parts = coordinate.split(':');
        coordinateKinds.add(int.parse(parts[0]));
        coordinateAuthors.add(parts[1]);
      }
      if (wantedConflictKeys.isEmpty) return <HiddenEvent>[];

      // Filters combine with AND, so an explicit pubKeys/kinds is already at
      // least as narrow as the coordinates it is combined with.
      queryPubKeys ??= coordinateAuthors.toList();
      queryKinds ??= coordinateKinds.toList();
    }

    var candidates = await _loadRawEvents(
      ids: ids,
      pubKeys: queryPubKeys,
      kinds: queryKinds,
      tags: tags,
      since: since,
      until: until,
      search: search,
    );
    if (wantedConflictKeys != null) {
      candidates = candidates
          .where(
            (event) => wantedConflictKeys!.contains(
              EventCacheStateRecord.conflictKeyFor(event),
            ),
          )
          .toList();
    }
    if (candidates.isEmpty) return <HiddenEvent>[];

    final currentTime = now ?? Nip01Event.secondsSinceEpoch();
    final state = await _resolveState(candidates, currentTime);

    final hidden = <HiddenEvent>[];
    for (final event in candidates) {
      final record = state[event.id];
      if (record == null) continue;

      final eventReasons = hiddenReasons(record, currentTime);
      if (eventReasons.isEmpty) continue;
      if (!eventReasons.any(reasons.contains)) continue;

      hidden.add(
        HiddenEvent(event: event, state: record, reasons: eventReasons),
      );
    }

    hidden.sort((a, b) {
      final byTime = b.event.createdAt.compareTo(a.event.createdAt);
      return byTime != 0 ? byTime : a.event.id.compareTo(b.event.id);
    });

    if (limit != null && limit > 0 && hidden.length > limit) {
      return hidden.take(limit).toList();
    }
    return hidden;
  }

  /// Why visible reads hide the event behind [record], empty when they do not.
  ///
  /// `superseded` is reported only for an event that is neither deleted nor
  /// expired: those two exclude an event from winning its conflict domain, so
  /// they would otherwise always come with a redundant `superseded`.
  static Set<HiddenEventReason> hiddenReasons(
    EventCacheStateRecord record,
    int now,
  ) {
    final reasons = <HiddenEventReason>{};
    if (record.isExpiredAt(now)) {
      reasons.add(HiddenEventReason.expired);
    }
    if (record.isDeleted) {
      reasons.add(HiddenEventReason.deleted);
    }
    if (reasons.isEmpty &&
        !record.isCurrent &&
        EventKindClassification.isReplaceableKind(record.kind)) {
      reasons.add(HiddenEventReason.superseded);
    }
    return reasons;
  }

  Future<Map<String, EventCacheStateRecord>> _resolveState(
    List<Nip01Event> candidates,
    int now,
  ) async {
    final authors = <String>{};
    final conflictKeys = <String>{};
    final replacementGroups = <(String, int), Set<String>>{};
    for (final event in candidates) {
      authors.add(event.pubKey);
      final conflictKey = EventCacheStateRecord.conflictKeyFor(event);
      if (conflictKey == null) continue;
      conflictKeys.add(conflictKey);
      replacementGroups
          .putIfAbsent((event.pubKey, event.kind), () => <String>{})
          .add(event.getDtag() ?? '');
    }

    final byId = {for (final event in candidates) event.id: event};
    final authorList = authors.toList();
    for (var start = 0; start < authorList.length; start += _authorBatchSize) {
      final end = (start + _authorBatchSize).clamp(0, authorList.length);
      // Include all author deletions: they may delete a successor that was
      // excluded by the original query, leaving a candidate current again.
      final deletions = await _loadRawEvents(
        pubKeys: authorList.sublist(start, end),
        kinds: const [Deletion.kKind],
      );
      for (final event in deletions) {
        byId[event.id] = event;
      }
    }

    void addContext(List<Nip01Event> context) {
      for (final event in context) {
        // The tag index can match a later d-tag. NIP-01 coordinates use the
        // exact first d-tag instead.
        if (conflictKeys.contains(
          EventCacheStateRecord.conflictKeyFor(event),
        )) {
          byId[event.id] = event;
        }
      }
    }

    final authorsByKind = <int, List<String>>{};
    for (final entry in replacementGroups.entries) {
      final (author, kind) = entry.key;
      final dTags = entry.value;
      // Missing and empty d-tags share a conflict domain, and a tag filter
      // cannot find a missing tag, so those coordinates need an author/kind
      // read instead. A whitespace-only d-tag is a real value and stays on the
      // tag path.
      final useTagFilter =
          EventKindClassification.isParameterizedReplaceableKind(kind) &&
          dTags.every((value) => value.isNotEmpty);
      if (!useTagFilter) {
        authorsByKind.putIfAbsent(kind, () => <String>[]).add(author);
        continue;
      }
      final values = dTags.toList();
      for (var start = 0; start < values.length; start += _tagBatchSize) {
        final end = (start + _tagBatchSize).clamp(0, values.length);
        addContext(
          await _loadRawEvents(
            pubKeys: [author],
            kinds: [kind],
            tags: {'d': values.sublist(start, end)},
          ),
        );
      }
    }

    for (final MapEntry(key: kind, value: kindAuthors)
        in authorsByKind.entries) {
      for (
        var start = 0;
        start < kindAuthors.length;
        start += _authorBatchSize
      ) {
        final end = (start + _authorBatchSize).clamp(0, kindAuthors.length);
        addContext(
          await _loadRawEvents(
            pubKeys: kindAuthors.sublist(start, end),
            kinds: [kind],
          ),
        );
      }
    }

    return {
      for (final record in EventCacheStateRecord.buildForEvents(
        byId.values.toList(),
        now: now,
      ))
        record.eventId: record,
    };
  }
}
