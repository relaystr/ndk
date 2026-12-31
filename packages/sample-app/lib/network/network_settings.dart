// The gossip API is what this configures, and may still change.
// ignore_for_file: experimental_member_use
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:ndk/ndk.dart';

/// How the `Ndk` of the app reaches relays. Fixed once it is created, so a
/// change applies at the next start.
@immutable
class NetworkSettings {
  const NetworkSettings({
    this.usePipelines = false,
    this.keepRelays = false,
    this.useSuggestedRelays = false,
  });

  /// Settings from untrusted [json], with defaults for what is not usable.
  factory NetworkSettings.fromJson(Object? json) {
    bool flag(String name) => json is Map && json[name] == true;
    return NetworkSettings(
      usePipelines: flag('usePipelines'),
      keepRelays: flag('keepRelays'),
      useSuggestedRelays: flag('useSuggestedRelays'),
    );
  }

  /// how many inboxes of each person an event is sent to
  static const maxInboxes = 5;

  /// the relays asked for relay lists
  static const defaultDiscoveryRelays = [
    'wss://purplepag.es',
    'wss://relay.damus.io',
    'wss://nos.lol',
  ];

  /// whether to use the pipelines with gossip instead of the engine
  final bool usePipelines;

  /// whether gossip keeps the relays it picked, instead of choosing them anew
  /// for each request
  final bool keepRelays;

  /// whether gossip publishes to relays that tags suggest, for people without a
  /// relay list
  final bool useSuggestedRelays;

  /// The gossip routing to give to the `Ndk`, null to use the engine.
  Gossip? createGossip({
    List<String> discoveryRelays = defaultDiscoveryRelays,
    bool allowLocalRelays = false,
  }) => usePipelines
      ? Gossip(
          discoveryRelays: discoveryRelays,
          maxInboxRelays: maxInboxes,
          allowLocalRelays: allowLocalRelays,
          useInferredRelays: useSuggestedRelays,
          strategy: keepRelays
              ? PrecomputedStrategy()
              : const DynamicStrategy(),
        )
      : null;

  NetworkSettings copyWith({
    bool? usePipelines,
    bool? keepRelays,
    bool? useSuggestedRelays,
  }) => NetworkSettings(
    usePipelines: usePipelines ?? this.usePipelines,
    keepRelays: keepRelays ?? this.keepRelays,
    useSuggestedRelays: useSuggestedRelays ?? this.useSuggestedRelays,
  );

  Map<String, bool> toJson() => {
    'usePipelines': usePipelines,
    'keepRelays': keepRelays,
    'useSuggestedRelays': useSuggestedRelays,
  };

  @override
  bool operator ==(Object other) =>
      other is NetworkSettings &&
      usePipelines == other.usePipelines &&
      keepRelays == other.keepRelays &&
      useSuggestedRelays == other.useSuggestedRelays;

  @override
  int get hashCode => Object.hash(usePipelines, keepRelays, useSuggestedRelays);
}

/// Keeps the [NetworkSettings] between starts.
class NetworkSettingsStore {
  const NetworkSettingsStore(this._storage);

  static const _key = 'ndk_demo_network_settings';

  final FlutterSecureStorage _storage;

  /// The saved settings, or the defaults when there are none to read.
  Future<NetworkSettings> load() async {
    try {
      final saved = await _storage.read(key: _key);
      return NetworkSettings.fromJson(saved == null ? null : jsonDecode(saved));
    } catch (_) {
      return const NetworkSettings();
    }
  }

  Future<void> save(NetworkSettings settings) =>
      _storage.write(key: _key, value: jsonEncode(settings));
}
