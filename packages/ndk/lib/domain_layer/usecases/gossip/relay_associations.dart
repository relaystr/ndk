import 'package:ndk_core/domain_layer/entities/read_write.dart';

/// Why a relay is associated with a pubkey, strongest first.
enum RelayEvidence {
  /// the application configured it
  configured,

  /// the user's NIP-65 relay list declares it
  nip65,

  /// the content of the user's kind-3 event declares it
  contactList,

  /// an `nprofile`, NIP-05 or tag hint names it
  hint,

  /// an event of the user was seen on it
  observed,
}

/// What is known about the relays of a pubkey in one direction.
enum RelayListStatus {
  /// a list names at least one usable relay
  found,

  /// there is a list, but it names no usable relay in this direction
  noneUsable,

  /// every discovery relay answered and none has a list
  absent,

  /// no list is known, and nothing confirmed that there is none
  unknown,
}

/// A relay associated with a pubkey, and why.
class RelayAssociation {
  /// normalized relay url
  final String relayUrl;

  /// where the association comes from
  final RelayEvidence evidence;

  /// Creates an association.
  const RelayAssociation(this.relayUrl, this.evidence);

  @override
  bool operator ==(Object other) =>
      other is RelayAssociation &&
      other.relayUrl == relayUrl &&
      other.evidence == evidence;

  @override
  int get hashCode => Object.hash(relayUrl, evidence);

  @override
  String toString() => '$relayUrl (${evidence.name})';
}

/// A relay [pubkey] may be found on, without the user having declared it.
class RelayHint {
  /// whom the hint is about
  final String pubkey;

  /// the relay, as received
  final String relayUrl;

  /// whether an event of the user was seen there, rather than a hint naming it
  final bool isObserved;

  /// Creates a hint.
  const RelayHint({
    required this.pubkey,
    required this.relayUrl,
    this.isObserved = false,
  });
}

/// The relays of one pubkey in one direction.
class PubkeyRelays {
  /// whose relays these are
  final String pubkey;

  /// what is known about them
  final RelayListStatus status;

  /// The declared relays in the order of the list. Empty unless [status] is
  /// [RelayListStatus.found].
  final List<RelayAssociation> declared;

  /// Relays only suggested by hints. Empty as soon as a list exists, so that a
  /// list never gains relays or directions its author left out.
  final List<RelayAssociation> inferred;

  /// when discovery last got an answer about [pubkey], null if it never did
  final DateTime? checkedAt;

  /// whether a newer list may exist that could not be looked up
  final bool isStale;

  /// Creates the relays of one pubkey.
  PubkeyRelays({
    required this.pubkey,
    required this.status,
    Iterable<RelayAssociation> declared = const [],
    Iterable<RelayAssociation> inferred = const [],
    this.checkedAt,
    this.isStale = false,
  }) : declared = List.unmodifiable(declared),
       inferred = List.unmodifiable(inferred);

  /// urls of the [declared] relays
  Iterable<String> get declaredUrls =>
      declared.map((association) => association.relayUrl);
}

/// The outcome of a directory lookup, with an entry for every pubkey asked for.
class RelayLookupResult {
  /// the direction that was looked up
  final RelayDirection direction;

  /// the relays of each pubkey asked for
  final Map<String, PubkeyRelays> byPubkey;

  /// Creates a result.
  RelayLookupResult({
    required this.direction,
    required Map<String, PubkeyRelays> byPubkey,
  }) : byPubkey = Map.unmodifiable(byPubkey);

  /// pubkeys without a usable declared relay
  Set<String> get unresolved => {
    for (final relays in byPubkey.values)
      if (relays.status != RelayListStatus.found) relays.pubkey,
  };

  /// whether every pubkey has a current answer, even if that answer is that
  /// there is no list
  bool get isComplete => byPubkey.values.every(
    (relays) => relays.status != RelayListStatus.unknown && !relays.isStale,
  );
}
