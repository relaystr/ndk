import 'dart:async';

import 'package:ndk/domain_layer/repositories/stores/relay_set_store.dart';
import 'package:ndk/domain_layer/usecases/gossip/gossip_context.dart';
import 'package:ndk/domain_layer/usecases/gossip/gossip_relay_directory.dart';
import 'package:ndk/domain_layer/usecases/gossip/relay_directory.dart';
import 'package:ndk/entities.dart';
import 'package:ndk_core/domain_layer/entities/relay_health.dart';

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

/// A pubkey or event id that differs per [n].
String key(int n) => n.toRadixString(16).padLeft(64, '0');

class MemoryGossip implements GossipContext, KnownEvents {
  final MemoryRelayLists lists;
  final List<Nip01Event> events;
  final Set<String> refused;
  bool eventsHang = false;
  final List<Set<String>> loadedIds = [];

  @override
  final List<String> fallbackRelays;

  @override
  final List<String> discoveryRelays;

  @override
  Map<String, RelayHealth> relayHealth = const {};

  @override
  late RelayDirectory directory = GossipRelayDirectory(
    store: lists,
    isAllowed: isAllowed,
  );

  MemoryGossip({
    List<Nip01Event> lists = const [],
    this.events = const [],
    this.refused = const {},
    this.fallbackRelays = const ['wss://fallback.test'],
    this.discoveryRelays = const ['wss://indexer.test'],
  }) : lists = MemoryRelayLists(lists);

  @override
  KnownEvents get knownEvents => this;

  @override
  Future<List<Nip01Event>> load(Set<String> ids) async {
    loadedIds.add(ids);
    if (eventsHang) await Completer<void>().future;
    return events.where((event) => ids.contains(event.id)).toList();
  }

  @override
  bool isAllowed(String relayUrl) => !refused.contains(relayUrl);

  @override
  RelaySetStore? relaySets;

  final Set<String> configured = {};

  @override
  bool isConfigured(String pubkey) => configured.contains(pubkey);
}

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
