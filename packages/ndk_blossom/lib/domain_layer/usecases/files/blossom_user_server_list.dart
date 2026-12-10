import 'package:ndk_core/domain_layer/entities/broadcast_state.dart';
import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

import '../../repositories/blossom_ports.dart';
import 'blossom.dart';

/// Blossom User Server List used to manage the blossom servers of a user
class BlossomUserServerList {
  final BlossomRequests _requests;
  final BlossomBroadcast _broadcast;
  final BlossomAccounts _accounts;

  BlossomUserServerList({
    required this._requests,
    required this._broadcast,
    required this._accounts,
  });

  /// Get user server list \
  /// returns list of server urls \
  /// returns null if the user has no server list
  Future<List<String>?> getUserServerList({
    required List<String> pubkeys,
  }) async {
    final data = await _requests.queryEvents(
      timeout: Duration(seconds: 5),
      filter: Filter(authors: pubkeys, kinds: [Blossom.kBlossomUserServerList]),
    );
    data.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (data.isEmpty) {
      return null;
    }

    final List<String> foundServers = [];

    for (final tag in data.first.tags) {
      if (tag.length > 1 && tag[0] == 'server') {
        foundServers.add(tag[1]);
      }
    }

    return foundServers;
  }

  /// Publish user server list \
  /// order of [serverUrlsOrdered] is important, the first server is the most trusted server
  Future<List<RelayBroadcastResponse>> publishUserServerList({
    required List<String> serverUrlsOrdered,
  }) async {
    if (serverUrlsOrdered.isEmpty) {
      throw Exception("serverUrlsOrdered is empty");
    }

    final account = _accounts.getLoggedAccount();
    if (account == null) {
      throw "Not logged in";
    }

    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    final Nip01Event myServerList = Nip01Event(
      content: "",
      pubKey: account.pubkey,
      kind: Blossom.kBlossomUserServerList,
      createdAt: now,
      tags: [
        for (var i = 0; i < serverUrlsOrdered.length; i++)
          ["server", serverUrlsOrdered[i]],
      ],
    );

    return _broadcast.broadcastEvent(myServerList);
  }
}
