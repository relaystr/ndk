import 'package:collection/collection.dart';

import 'pubkey_mapping.dart';
import 'read_write.dart';
import 'relay_connection_key.dart';
import 'request_state.dart';
import 'filter.dart';

class RelaySet {
  String get id => buildId(name, pubKey);

  Iterable<String> get urls => relaysMap.keys;

  late String name;

  late String pubKey;

  int relayMinCountPerPubkey;

  RelayDirection direction;

  // relay url -> covered pubKeys
  Map<String, List<PubkeyMapping>> relaysMap = {};

  bool fallbackToBootstrapRelays = true;

  List<NotCoveredPubKey> notCoveredPubkeys = [];

  /// when it was calculated, in seconds since the epoch, null if unknown
  int? createdAt;

  RelaySet({
    required this.name,
    required this.pubKey,
    this.relayMinCountPerPubkey = 0,
    required this.relaysMap,
    this.notCoveredPubkeys = const [],
    required this.direction,
    this.fallbackToBootstrapRelays = true,
    this.createdAt,
  });

  static String buildId(String name, String pubKey) {
    return "$name,$pubKey";
  }

  static const int kMaxAuthorsPerRequest = 100;

  void splitIntoRequests(Filter filter, RequestState groupRequest) {
    for (final entry in relaysMap.entries) {
      final String url = entry.key;
      final connectionKey = RelayConnectionKey.forAuth(
        url,
        groupRequest.request.auth,
      );
      if (connectionKey == null) {
        continue;
      }
      List<PubkeyMapping> pubKeyMappings = entry.value;
      if (pubKeyMappings.isEmpty) {
        groupRequest.addRequest(connectionKey, [filter]);
      } else if (filter.authors != null &&
          filter.authors!.isNotEmpty &&
          direction == RelayDirection.outbox) {
        List<String> pubKeysForRelay = [];
        for (String pubKey in filter.authors!) {
          if (pubKeyMappings.any(
            (pubKeyMapping) =>
                pubKey == pubKeyMapping.pubKey ||
                notCoveredPubkeys.any((element) => element.pubKey == pubKey),
          )) {
            pubKeysForRelay.add(pubKey);
          }
        }
        if (pubKeysForRelay.isNotEmpty) {
          groupRequest.addRequest(
            connectionKey,
            sliceFilterAuthors(filter.cloneWithAuthors(pubKeysForRelay)),
          );
        }
      } else if (filter.pTags != null &&
          filter.pTags!.isNotEmpty &&
          direction == RelayDirection.inbox) {
        List<String> pubKeysForRelay = [];
        for (String pubKey in filter.pTags!) {
          if (pubKeyMappings.any(
            (pubKeyMapping) =>
                pubKey == pubKeyMapping.pubKey ||
                notCoveredPubkeys.any((element) => element.pubKey == pubKey),
          )) {
            pubKeysForRelay.add(pubKey);
          }
        }
        if (pubKeysForRelay.isNotEmpty) {
          groupRequest.addRequest(
            connectionKey,
            sliceFilterAuthors(filter.cloneWithPTags(pubKeysForRelay)),
          );
        }
      } else if (filter.eTags != null && direction == RelayDirection.inbox) {
        groupRequest.addRequest(connectionKey, [filter]);
      } else {
        /// TODO: Define what to do in this edge case
      }
    }
  }

  static List<Filter> sliceFilterAuthors(Filter filter) {
    if (filter.authors != null &&
        filter.authors!.length > kMaxAuthorsPerRequest) {
      return filter.authors!
          .slices(kMaxAuthorsPerRequest)
          .map((slice) => filter.cloneWithAuthors(slice))
          .toList();
    } else {
      return [filter];
    }
  }

  void addMoreRelays(Map<String, List<PubkeyMapping>> more) {
    more.forEach((key, value) {
      if (!relaysMap.keys.contains(key)) {
        relaysMap[key] = value;
      }
    });
  }
}

class NotCoveredPubKey {
  String pubKey;
  int coverage;

  NotCoveredPubKey(this.pubKey, this.coverage);
}
