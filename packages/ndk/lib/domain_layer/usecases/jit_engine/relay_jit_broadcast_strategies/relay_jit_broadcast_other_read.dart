import 'dart:math';

import '../../../../config/broadcast_defaults.dart';

import 'package:ndk_core/shared/nips/nip01/client_msg.dart';
import 'package:ndk_core/domain_layer/entities/connection_source.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/broadcast_state.dart';
import 'package:ndk_core/domain_layer/entities/relay_connectivity.dart';

import '../../../repositories/cache_manager.dart';

import 'package:ndk_core/domain_layer/usecases/relay_manager.dart';

import '../../user_relay_lists/user_relay_lists.dart';

/// broadcast to other read relays
class RelayJitBroadcastOtherReadStrategy {
  /// publish event to nip65 inbox of specified people
  /// [pubkeysOfInbox] list of pubkeys, the inbox relays of these pubkeys are used
  /// [onMessage] callback for new connected relays
  static Future broadcast({
    required Nip01Event eventToPublish,
    required CacheManager cacheManager,
    required RelayManager relayManager,
    required List<String> pubkeysOfInbox,
    required BroadcastState broadcastState,
  }) async {
    final nip65Data = await UserRelayLists.getUserRelayListCacheLatest(
      pubkeys: pubkeysOfInbox,
      userRelayListStore: cacheManager,
    );

    List<String> myWriteRelayUrls = [];

    /// filter read relays
    for (final userNip65 in nip65Data) {
      final completeList = userNip65.relays.entries
          .where((element) => element.value.isRead)
          .map((e) => e.key)
          .toList();

      // cut list of at a certain threshold
      final maxList = completeList.sublist(
        0,
        min(
          completeList.length,
          BroadcastDefaults.MAX_INBOX_RELAYS_TO_BROADCAST,
        ),
      );
      myWriteRelayUrls.addAll(maxList);
    }

    // Deduplicate relay URLs
    final uniqueRelayUrls = myWriteRelayUrls.toSet().toList();

    // function to send message to relay
    void sendToRelay({required RelayConnectivity relay}) {
      final myClientMsg = ClientMsg(
        ClientMsgType.kEvent,
        event: eventToPublish,
      );
      relayManager.send(relay, myClientMsg);
    }

    // Function to handle broadcasting to a single relay
    Future<void> sendToUrl(String relayUrl) async {
      // register relay broadcast
      relayManager.registerRelayBroadcast(
        broadcastState: broadcastState,
        eventToPublish: eventToPublish,
        relayUrl: relayUrl,
      );

      try {
        final connection = await relayManager.connectionForBroadcast(
          relayUrl,
          broadcastState.auth,
          connectionSource: ConnectionSource.broadcastOther,
          pausing: broadcastState,
        );
        final relay = connection.first;
        if (relay == null) {
          relayManager.failBroadcast(
            broadcastState,
            relayUrl,
            "error: no connection could carry this broadcast: "
            "${connection.second}",
          );
          return;
        }
        sendToRelay(relay: relay);
      } catch (e) {
        relayManager.failBroadcast(
          broadcastState,
          relayUrl,
          "broadcast error: $e",
        );
      }
    }

    // Broadcast to all relays in parallel
    await Future.wait(uniqueRelayUrls.map(sendToUrl), eagerError: false);
  }
}
