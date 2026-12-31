import 'package:collection/collection.dart';
import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';

import 'gossip_context.dart';
import 'gossip_scope.dart';
import 'relay_list_events.dart';

/// A filter taken apart by whose relays its events are on.
class KeyedFilter {
  static const int _maxValues = 100;
  static const int _maxLookups = 100;

  /// whether its events are on the outboxes or the inboxes of the [pubkeys]
  final RelayDirection direction;

  /// what remains for relays nobody declared
  final List<Filter> rest;

  final Map<String, Set<String>> _valuesOf;
  final Filter Function(List<String> values) _withValues;

  KeyedFilter._({
    required this.direction,
    required this._valuesOf,
    required this._withValues,
    required this.rest,
  });

  KeyedFilter._whole(Filter filter)
    : direction = RelayDirection.outbox,
      rest = [filter.clone()],
      _valuesOf = const {},
      _withValues = ((_) => filter.clone());

  /// whose relays to ask
  Iterable<String> get pubkeys => _valuesOf.keys;

  /// The filters for a relay of [pubkeys]. They keep every other constraint.
  List<Filter> forPubkeys(Iterable<String> pubkeys) => _sliced(
    {for (final pubkey in pubkeys) ...?_valuesOf[pubkey]}.toList(),
    _withValues,
  );

  static List<Filter> _sliced(
    List<String> values,
    Filter Function(List<String> values) withValues,
  ) => values.slices(_maxValues).map(withValues).toList();

  /// Takes [filter] apart. Events by someone are on their outboxes, those
  /// mentioning them or replying to them on their inboxes.
  ///
  /// The author of an event that is only named by its id comes from
  /// [knownEvents], which are waited for until [ended] completes. Kinds that
  /// gossip does not route remain.
  static Future<KeyedFilter> of(
    Filter filter, {
    required KnownEvents knownEvents,
    required Future<void> ended,
  }) async {
    if (filter.getTag(groupTag) != null) return KeyedFilter._whole(filter);
    final kinds = filter.kinds ?? const [];
    final otherKinds = kinds.whereNot(isGossipKind).toList();
    if (otherKinds.isEmpty) return _byKey(filter, knownEvents, ended);
    if (otherKinds.length == kinds.length) return KeyedFilter._whole(filter);

    final routed = await _byKey(
      filter.clone()..kinds = kinds.where(isGossipKind).toList(),
      knownEvents,
      ended,
    );
    return KeyedFilter._(
      direction: routed.direction,
      valuesOf: routed._valuesOf,
      withValues: routed._withValues,
      rest: [...routed.rest, filter.clone()..kinds = otherKinds],
    );
  }

  static Future<KeyedFilter> _byKey(
    Filter filter,
    KnownEvents knownEvents,
    Future<void> ended,
  ) async {
    final authors = filter.authors ?? const [];
    if (authors.isNotEmpty) {
      return _byPubkey(
        authors,
        RelayDirection.outbox,
        (value) => value,
        filter.cloneWithAuthors,
      );
    }
    for (final tag in const ['p', 'P', 'e', 'E', 'a', 'A', 'q']) {
      final values = filter.getTag(tag) ?? const [];
      if (values.isEmpty) continue;
      final events = tag.toLowerCase() == 'p'
          ? const {}
          : await knownEvents.find(
              values.toSet(),
              max: _maxLookups,
              ended: ended,
            );
      return _byPubkey(
        values,
        RelayDirection.inbox,
        (value) => tag.toLowerCase() == 'p'
            ? value
            : coordinateAuthor(value) ?? events[value]?.pubKey,
        (values) => filter.clone()..setTag(tag, values),
      );
    }
    return KeyedFilter._whole(filter);
  }

  static KeyedFilter _byPubkey(
    List<String> values,
    RelayDirection direction,
    String? Function(String value) pubkeyOf,
    Filter Function(List<String> values) withValues,
  ) {
    final valuesOf = <String, Set<String>>{};
    final rest = <String>{};
    for (final value in values) {
      final pubkey = pubkeyOf(value);
      if (pubkey != null && isValidPubkey(pubkey)) {
        valuesOf.putIfAbsent(pubkey, () => {}).add(value);
      } else {
        rest.add(value);
      }
    }
    return KeyedFilter._(
      direction: direction,
      valuesOf: valuesOf,
      withValues: withValues,
      rest: _sliced(rest.toList(), withValues),
    );
  }
}
