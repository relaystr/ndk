import 'dart:async';

import 'package:meta/meta.dart';

import 'broadcast_pipeline/broadcast_delivery.dart';
import 'broadcast_state.dart';
import 'nip_01_event.dart';

/// the response to a low level broadcast request
class NdkBroadcastResponse {
  /// the event that is being published
  final Nip01Event publishEvent;

  final Stream<List<RelayBroadcastResponse>> _broadcastDoneStream;
  final Future<List<RelayBroadcastResponse>> _broadcastDoneFuture;

  /// completes when all relays have responded or timed out
  Future<List<RelayBroadcastResponse>> get broadcastDoneFuture =>
      _broadcastDoneFuture;

  /// stream of state updates \
  Stream<List<RelayBroadcastResponse>> get broadcastDone =>
      _broadcastDoneStream;

  /// Where the event stands after each change, and why each relay was chosen.
  ///
  /// Unlike [broadcastDone] it goes on until every relay is accounted for or the
  /// broadcast timed out. A broadcast that fails before it is sent just closes
  /// it. Empty unless the broadcast pipeline is used.
  @experimental
  final Stream<BroadcastDelivery> deliveryUpdates;

  /// Where the event ended up, once nothing changes any more.
  ///
  /// This may be later than [broadcastDoneFuture], which only waits for the
  /// requested share of relays. Null for a broadcast that failed before it was
  /// sent, and unless the broadcast pipeline is used.
  @experimental
  final Future<BroadcastDelivery?> deliveryDone;

  /// creates a new [NdkBroadcastResponse] instance
  NdkBroadcastResponse({
    required this.publishEvent,
    required Stream<List<RelayBroadcastResponse>> broadcastDoneStream,
    Future<List<RelayBroadcastResponse>>? broadcastDoneFuture,
    this.deliveryUpdates = const Stream.empty(),
    Future<BroadcastDelivery?>? deliveryDone,
  }) : deliveryDone = deliveryDone ?? Future.value(),
       _broadcastDoneStream = broadcastDoneStream,
       _broadcastDoneFuture = broadcastDoneFuture ?? broadcastDoneStream.last;
}
