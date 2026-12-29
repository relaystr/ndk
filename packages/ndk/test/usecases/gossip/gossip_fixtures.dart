import 'dart:async';

import 'package:ndk/domain_layer/usecases/gossip/relay_directory.dart';
import 'package:ndk/entities.dart';

const alice =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const bob = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const carol =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

Nip01Event relayList(
  String pubkey,
  List<List<String>> tags, {
  int createdAt = 1700000000,
}) => Nip01Event(
  pubKey: pubkey,
  kind: Nip65.kKind,
  tags: tags,
  content: '',
  createdAt: createdAt,
  sig: 'sig-of-$pubkey',
);

Nip01Event contactList(String pubkey, String content) => Nip01Event(
  pubKey: pubkey,
  kind: ContactList.kKind,
  tags: const [],
  content: content,
  createdAt: 1700000000,
);

class MemoryRelayLists implements RelayListStore {
  final List<Nip01Event> events;
  bool failsToLoad;
  bool failsToSave;
  bool hangs = false;
  final List<Set<String>> loaded = [];
  final List<Nip01Event> saved = [];

  MemoryRelayLists(
    List<Nip01Event> events, {
    this.failsToLoad = false,
    this.failsToSave = false,
  }) : events = [...events];

  @override
  Future<List<Nip01Event>> load(Set<String> pubkeys, List<int> kinds) async {
    loaded.add(pubkeys);
    if (hangs) await Completer<void>().future;
    if (failsToLoad) throw StateError('cache is broken');
    return events;
  }

  @override
  Future<void> save(List<Nip01Event> events) async {
    if (hangs) await Completer<void>().future;
    if (failsToSave) throw StateError('disk is full');
    saved.addAll(events);
    this.events.addAll(events);
  }
}
