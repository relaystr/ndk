import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';
import 'package:ndk_core/shared/helpers/relay_helper.dart';

import '../../entities/contact_list.dart';
import '../../entities/nip_65.dart';
import 'relay_associations.dart';

const int _maxRelayUrlLength = 512;
const int _maxRelayTags = 1000;
const int _maxContactListContent = 64 * 1024;
final RegExp _pubkeyPattern = RegExp(r'^[0-9a-f]{64}$');

/// Whether [pubkey] is a lowercase hex key, the only form relays accept.
bool isValidPubkey(String pubkey) => _pubkeyPattern.hasMatch(pubkey);

/// [url] normalized, or null when it is not a usable relay url.
String? usableRelayUrl(String url) =>
    url.length > _maxRelayUrlLength ? null : cleanRelayUrl(url);

/// The kinds that carry relay lists.
List<int> relayListKinds({required bool contactLists}) => [
  Nip65.kKind,
  if (contactLists) ContactList.kKind,
];

/// Which list something is about, to tell an outdated one from a newer one.
typedef RelayListVersion = ({RelayEvidence evidence, int createdAt});

/// The relays a list declares, and which list it is.
typedef RelayListContent = ({
  RelayListVersion version,
  Map<String, ReadWriteMarker> relays,
});

/// The relay lists of one user, the latest event of each kind.
class RelayListEvents {
  final Map<int, Nip01Event> _latest = {};

  /// Keeps [event] if it replaces the one known for its kind, by the NIP-01
  /// rules for replaceable events.
  void add(Nip01Event event) {
    final known = _latest[event.kind];
    if (known == null || _replaces(event, known)) _latest[event.kind] = event;
  }

  /// the latest event of each kind
  Iterable<Nip01Event> get events => _latest.values;

  /// The list that counts, null without one. A kind-3 event only counts without
  /// a NIP-65 list.
  RelayListContent? content({required bool contactLists}) {
    final nip65 = _latest[Nip65.kKind];
    if (nip65 != null) {
      return (
        version: (evidence: RelayEvidence.nip65, createdAt: nip65.createdAt),
        relays: Nip65.fromEvent(_bounded(nip65)).relays,
      );
    }
    final contacts = contactLists ? _latest[ContactList.kKind] : null;
    if (contacts == null || contacts.content.length > _maxContactListContent) {
      return null;
    }
    final relays = ContactList.relaysFromContent(contacts);
    return relays.isEmpty
        ? null
        : (
            version: (
              evidence: RelayEvidence.contactList,
              createdAt: contacts.createdAt,
            ),
            relays: relays,
          );
  }

  static Nip01Event _bounded(Nip01Event event) => event.copyWith(
    tags: event.tags
        .take(_maxRelayTags)
        .where((tag) => tag.length > 1 && tag[1].length <= _maxRelayUrlLength)
        .toList(),
  );

  static bool _replaces(Nip01Event event, Nip01Event known) =>
      event.createdAt > known.createdAt ||
      event.createdAt == known.createdAt && event.id.compareTo(known.id) < 0;
}

/// Groups [events] by author, leaving out what [pubkeys] and [kinds] exclude.
Map<String, RelayListEvents> groupRelayLists(
  Iterable<Nip01Event> events, {
  required Set<String> pubkeys,
  required List<int> kinds,
}) {
  final byPubkey = <String, RelayListEvents>{};
  for (final event in events) {
    if (!pubkeys.contains(event.pubKey) || !kinds.contains(event.kind)) {
      continue;
    }
    byPubkey.putIfAbsent(event.pubKey, RelayListEvents.new).add(event);
  }
  return byPubkey;
}
