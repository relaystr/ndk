import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:ndk_core/shared/logger/logger.dart';
import 'package:ndk_core/shared/nips/nip01/helpers.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/read_write_marker.dart';

/// nip02 contact list
class ContactList {
  static const int kKind = 3;

  /// public key
  late String pubKey;

  /// contacts (public keys)
  List<String> contacts = [];

  /// contacts relays
  List<String> contactRelays = [];

  /// petnames
  List<String> petnames = [];

  /// followed tags
  List<String> followedTags = [];

  /// followed communities
  List<String> followedCommunities = [];

  /// followed events
  List<String> followedEvents = [];

  /// create at timestamp
  int createdAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;

  /// loaded at timestamp
  int? loadedTimestamp;

  /// relay sources
  List<String> sources = [];

  ContactList({required this.pubKey, required this.contacts});

  ContactList.fromEvent(Nip01Event event) {
    pubKey = event.pubKey;
    createdAt = event.createdAt;
    loadedTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    for (var tag in event.tags) {
      final length = tag.length;
      if (length <= 1) continue;
      final name = tag[0];
      final contact = tag[1];
      if (name == "p") {
        String relay = '';
        String petname = '';
        if (length > 2) {
          relay = tag[2];
          if (length > 3) {
            petname = tag[3];
          }
        }
        contacts.add(contact);
        contactRelays.add(relay);
        petnames.add(petname);
      } else if (name == "t" && length > 1) {
        var tagName = tag[1];
        followedTags.add(tagName);
      } else if (name == "a" && length > 1) {
        var id = tag[1];
        followedCommunities.add(id);
      } else if (name == "e" && length > 1) {
        var id = tag[1];
        followedEvents.add(id);
      }
    }
    // ignore: deprecated_member_use
    sources.addAll(event.sources);
  }

  static Map<String, ReadWriteMarker> relaysFromContent(Nip01Event event) {
    Map<String, ReadWriteMarker> map = {};
    if (Helpers.isNotBlank(event.content)) {
      try {
        Map<String, dynamic> json = jsonDecode(event.content);
        if (json.entries.isNotEmpty) {
          for (var entry in json.entries) {
            try {
              bool read = entry.value["read"] ?? false;
              bool write = entry.value["write"] ?? false;
              if (read || write) {
                map[entry.key] = ReadWriteMarker.from(read: read, write: write);
              }
            } catch (e) {
              try {
                Map<String, dynamic> decodedValue = jsonDecode(entry.value);
                bool read = decodedValue["read"] ?? false;
                bool write = decodedValue["write"] ?? false;
                if (read || write) {
                  map[entry.key] = ReadWriteMarker.from(
                    read: read,
                    write: write,
                  );
                }
                continue;
              } catch (e) {
                Logger.log.d(
                  () =>
                      "Could not parse relay ${entry.key} , entry : ${entry.value}",
                );
              }
              Logger.log.d(
                () =>
                    "Could not parse relay ${entry.key} , content : ${event.content}",
              );
            }
          }
        }
      } catch (e) {
        // invalid json in content, ignore
      }
    }
    return map;
  }

  List<List<String>> contactsToJson() {
    return contacts.map((contact) {
      int idx = contacts.indexOf(contact);
      List<String> list = [
        "p",
        contact,
        contactRelays.length > idx ? contactRelays[idx] : "",
        petnames.length > idx ? petnames[idx] : "",
      ];
      return list;
    }).toList();
  }

  List<List<String>> tagListToJson(List<String> list, String tag) {
    return list.map((value) {
      List<String> list = [tag, value];
      return list;
    }).toList();
  }

  Nip01Event toEvent() {
    return Nip01Event(
      pubKey: pubKey,
      kind: ContactList.kKind,
      tags: contactsToJson()
        ..addAll(tagListToJson(followedTags, "t"))
        ..addAll(tagListToJson(followedCommunities, "a"))
        ..addAll(tagListToJson(followedEvents, "e")),
      content: "",
      createdAt: createdAt,
    );
  }

  static const _listEquality = ListEquality<String>();

  /// Whether [other] is the same version of the same list: same [pubKey],
  /// [createdAt], [contacts] with their relays and petnames, [followedTags],
  /// [followedCommunities] and [followedEvents].
  ///
  /// A missing relay or petname is equal to an empty one, [toEvent] publishes
  /// both the same way. [sources] and [loadedTimestamp] are ignored, they tell
  /// how the list was fetched.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContactList &&
          runtimeType == other.runtimeType &&
          pubKey == other.pubKey &&
          createdAt == other.createdAt &&
          _listEquality.equals(contacts, other.contacts) &&
          _equalsPerContact(contactRelays, other.contactRelays) &&
          _equalsPerContact(petnames, other.petnames) &&
          _listEquality.equals(followedTags, other.followedTags) &&
          _listEquality.equals(
            followedCommunities,
            other.followedCommunities,
          ) &&
          _listEquality.equals(followedEvents, other.followedEvents);

  @override
  int get hashCode => pubKey.hashCode;

  bool _equalsPerContact(List<String> a, List<String> b) {
    for (var i = 0; i < contacts.length; i++) {
      if ((a.elementAtOrNull(i) ?? '') != (b.elementAtOrNull(i) ?? '')) {
        return false;
      }
    }
    return true;
  }
}
