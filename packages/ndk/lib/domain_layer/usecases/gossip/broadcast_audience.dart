import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/shared/logger/logger.dart';
import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

import '../../../shared/nips/nip09/deletion.dart';
import '../../../shared/nips/nip18/repost.dart';
import '../../../shared/nips/nip22/comment.dart';
import '../../../shared/nips/nip25/reactions.dart';
import 'gossip_context.dart';
import 'relay_associations.dart';
import 'relay_list_events.dart';

/// Names the recipients of an event, null to leave it to NDK.
typedef RecipientResolver = Iterable<String>? Function(Nip01Event event);

/// Whom a public event is meant for.
class BroadcastAudience {
  /// pubkeys that should find the event in their inbox, most important first
  final List<String> recipients;

  /// recipients beyond the limit
  final Set<String> leftOut;

  /// ids of referenced events whose author is unknown
  final Set<String> unresolvedReferences;

  /// relays on which the recipients may be found
  final List<RelayHint> hints;

  /// Creates an audience.
  const BroadcastAudience({
    this.recipients = const [],
    this.leftOut = const {},
    this.unresolvedReferences = const {},
    this.hints = const [],
  });
}

/// Finds out whom an event is meant for, from its tags and from the events it
/// refers to.
class AudienceResolver {
  static const Set<int> _privateKinds = {4, 13, 14, 15, 444, 445, 1059};

  final GossipContext _context;
  final RecipientResolver? _recipientsOf;

  /// how many recipients an event may have
  final int maxRecipients;

  /// how many referenced events are looked up
  final int maxReferences;

  /// Creates a resolver. [recipientsOf] is asked first.
  AudienceResolver({
    required this._context,
    this._recipientsOf,
    this.maxRecipients = 50,
    this.maxReferences = 20,
  });

  /// The audience of [event], null if it must stay out of gossip because it is
  /// private, ephemeral or belongs to a relay-based group.
  ///
  /// [relatedEvents] are looked at before the known events. A lookup that takes
  /// until [ended] completes counts as without result.
  Future<BroadcastAudience?> resolve(
    Nip01Event event, {
    List<Nip01Event> relatedEvents = const [],
    required Future<void> ended,
  }) async {
    if (!_isPublic(event)) return null;

    final named = _namedRecipients(event);
    if (named != null) return _limited(named, const []);

    final mentions = event.kind == Deletion.kKind
        ? _mentionsOfDeleted(event, relatedEvents)
        : _mentionsOf(event);
    final authors = await _authorsOf(mentions, relatedEvents, ended);

    return _limited(
      [
        for (final mention in mentions)
          ?mention.pubkey ?? authors[mention.eventId]?.pubKey,
      ],
      [
        for (final mention in mentions)
          for (final (relayUrl, isObserved) in [
            if (mention.relayHint case final hint?) (hint, false),
            for (final source in _sourcesOf(authors[mention.eventId]))
              (source, true),
          ])
            if (mention.pubkey ?? authors[mention.eventId]?.pubKey
                case final pubkey?)
              RelayHint(
                pubkey: pubkey,
                relayUrl: relayUrl,
                isObserved: isObserved,
              ),
      ],
      unresolvedReferences: {
        for (final mention in mentions)
          if (mention.pubkey == null && !authors.containsKey(mention.eventId))
            ?mention.eventId,
      },
    );
  }

  static bool _isPublic(Nip01Event event) =>
      !_privateKinds.contains(event.kind) &&
      !EventKindClassification.isEphemeralKind(event.kind) &&
      !event.tags.any((tag) => tag.firstOrNull == 'h');

  Iterable<String>? _namedRecipients(Nip01Event event) {
    try {
      return _recipientsOf?.call(event);
    } catch (error, stackTrace) {
      Logger.log.w(
        () => 'could not resolve the recipients of ${event.id}',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  BroadcastAudience _limited(
    Iterable<String> pubkeys,
    List<RelayHint> hints, {
    Set<String> unresolvedReferences = const {},
  }) {
    final recipients = pubkeys.where(isValidPubkey).toSet();
    return BroadcastAudience(
      recipients: recipients.take(maxRecipients).toList(),
      leftOut: recipients.skip(maxRecipients).toSet(),
      unresolvedReferences: unresolvedReferences,
      hints: hints,
    );
  }

  static List<_Mention> _mentionsOfDeleted(
    Nip01Event deletion,
    List<Nip01Event> relatedEvents,
  ) => [
    for (final original in relatedEvents)
      if (original.pubKey == deletion.pubKey && _isPublic(original))
        ..._mentionsOf(original),
  ];

  static List<_Mention> _mentionsOf(Nip01Event event) => switch (event.kind) {
    Nip01Event.kTextNodeKind => _mentions(event, const ['q', 'e', 'a', 'p']),
    Comment.kKind => _mentions(event, const [
      'e',
      'a',
      'E',
      'A',
      'P',
      'q',
      'p',
    ]),
    Repost.kKind ||
    Repost.kGenericKind => _mentions(event, const ['e', 'a', 'p']),
    Reaction.kKind => _reactionTarget(event),
    _ => const [],
  };

  /// NIP-25 puts the target last when a reaction also lists its thread.
  static List<_Mention> _reactionTarget(Nip01Event reaction) {
    for (final name in const ['p', 'a', 'e']) {
      final target = _mentions(reaction, [name]).lastOrNull;
      if (target != null) return [target];
    }
    return const [];
  }

  static List<_Mention> _mentions(Nip01Event event, List<String> tagNames) => [
    for (final name in tagNames)
      for (final tag in event.tags)
        if (tag.length > 1 && tag[0] == name) ?_Mention.of(tag),
  ];

  Future<Map<String, Nip01Event>> _authorsOf(
    List<_Mention> mentions,
    List<Nip01Event> relatedEvents,
    Future<void> ended,
  ) async {
    final ids = {
      for (final mention in mentions)
        if (mention.pubkey == null) ?mention.eventId,
    };
    final found = {
      for (final event in relatedEvents)
        if (ids.contains(event.id)) event.id: event,
    };
    final missing = ids
        .where((id) => !found.containsKey(id))
        .take(maxReferences)
        .toSet();
    if (missing.isEmpty) return found;

    try {
      final events = await Future.any([
        _context.knownEvents.load(missing),
        ended.then((_) => const <Nip01Event>[]),
      ]);
      for (final event in events) {
        if (missing.contains(event.id)) found[event.id] = event;
      }
    } catch (error, stackTrace) {
      Logger.log.w(
        () => 'could not load referenced events',
        error: error,
        stackTrace: stackTrace,
      );
    }
    return found;
  }

  static List<String> _sourcesOf(Nip01Event? event) =>
      // ignore: deprecated_member_use
      event?.sources ?? const [];
}

class _Mention {
  final String? pubkey;
  final String? eventId;
  final String? relayHint;

  const _Mention({this.pubkey, this.eventId, this.relayHint});

  static _Mention? of(List<String> tag) {
    final value = tag[1];
    final relayHint = tag.elementAtOrNull(2);
    if (tag[0] == 'p' || tag[0] == 'P') {
      return isValidPubkey(value)
          ? _Mention(pubkey: value, relayHint: relayHint)
          : null;
    }
    final author = _coordinateAuthor(value);
    if (author != null) return _Mention(pubkey: author, relayHint: relayHint);
    if (!isValidPubkey(value)) return null;
    return _Mention(
      eventId: value,
      pubkey: tag.skip(3).take(2).where(isValidPubkey).firstOrNull,
      relayHint: relayHint,
    );
  }

  static String? _coordinateAuthor(String value) {
    final parts = value.split(':');
    return parts.length > 2 &&
            int.tryParse(parts[0]) != null &&
            isValidPubkey(parts[1])
        ? parts[1]
        : null;
  }
}
