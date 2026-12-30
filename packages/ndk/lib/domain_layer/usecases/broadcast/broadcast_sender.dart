import 'package:ndk/ndk.dart';

import 'package:ndk_core/shared/helpers/relay_helper.dart';
import 'package:ndk_core/domain_layer/entities/broadcast_state.dart';
import 'package:ndk_core/domain_layer/entities/global_state.dart';
import 'package:ndk_core/domain_layer/usecases/broadcast_pipeline/broadcast_pipeline.dart';
import 'package:ndk_core/domain_layer/usecases/engines/network_engine.dart';

/// Low-level broadcaster that sends events to relays immediately. \
/// Has no queue, retry, or persistence logic. \
/// Both the public [Broadcast] facade and [PendingBroadcastDelivery] retry path
/// delegate here so the retry path never re-enters queue enrollment.
class BroadcastSender {
  final NetworkEngine _engine;
  final Accounts _accounts;
  final EventStore _eventStore;
  final GlobalState _globalState;
  final double _considerDonePercent;
  final Duration _timeout;
  final bool _saveToCache;
  final BroadcastPipeline? _pipeline;
  final Map<String, int> _pipelineBroadcasts = {};

  /// Creates a sender that goes through [pipeline], or through [networkEngine]
  /// without one.
  BroadcastSender({
    required this._globalState,
    required this._eventStore,
    required NetworkEngine networkEngine,
    required this._accounts,
    required this._considerDonePercent,
    required this._timeout,
    required this._saveToCache,
    this._pipeline,
  }) : _engine = networkEngine;

  bool isEventInFlight(String eventId) {
    return _globalState.inFlightBroadcasts.containsKey(eventId) ||
        _pipelineBroadcasts.containsKey(eventId);
  }

  /// [throws] if the default signer and the custom signer are null \
  /// [returns] the signer that is not null, if both are provided returns [customSigner]
  EventSigner _checkSinger({EventSigner? customSigner}) {
    if (_accounts.isNotLoggedIn && customSigner == null) {
      throw "cannot broadcast without a signer!";
    }
    return customSigner ?? _accounts.getLoggedAccount()!.signer;
  }

  /// Sends [nostrEvent] to relays now. No queue enrollment, no retry. \
  /// [specificRelays] disables inbox/outbox (gossip) and broadcasts to the relays specified \
  /// [customSigner] if you want to use a different signer than the one from currently logged in user in [Accounts] \
  /// [considerDonePercent] the percentage (0.0, 1.0) of relays that need to respond with "OK" for the broadcast to be considered done (overrides the default value) \
  /// [timeout] the timeout for the broadcast (overrides the default timeout) \
  /// [saveToCache] whether to save the event to cache (overrides the default value from config) \
  /// [auth] which identity this broadcast may be attributed to on relays (NIP-42), see [AuthPolicy] \
  /// [relatedEvents] events [nostrEvent] is about, they only help routing \
  /// [returns] a [NdkBroadcastResponse] object containing the result => success per relay
  NdkBroadcastResponse broadcast({
    required Nip01Event nostrEvent,
    Iterable<String>? specificRelays,
    EventSigner? customSigner,
    double? considerDonePercent,
    Duration? timeout,
    bool? saveToCache,
    AuthPolicy? auth,
    Iterable<Nip01Event> relatedEvents = const [],
  }) {
    final myConsiderDonePercent = considerDonePercent ?? _considerDonePercent;
    final myTimeout = timeout ?? _timeout;
    final mySaveToCache = saveToCache ?? _saveToCache;

    if (auth is AuthPolicyRequire && !auth.account.signer.canSign()) {
      throw BroadcastAuthUnavailableException(auth.account.pubkey);
    }

    final signer = nostrEvent.sig == null
        ? _checkSinger(customSigner: customSigner)
        : null;

    final pipeline = _pipeline;
    if (pipeline != null) {
      if (mySaveToCache) {
        _eventStore.saveEvent(nostrEvent);
      }
      return _track(
        pipeline.broadcast(
          event: nostrEvent,
          signer: signer,
          explicitRelays: specificRelays,
          considerDonePercent: myConsiderDonePercent,
          timeout: myTimeout,
          auth: auth,
          relatedEvents: relatedEvents,
        ),
      );
    }

    final broadcastState = BroadcastState(
      considerDonePercent: myConsiderDonePercent,
      timeout: myTimeout,
      auth: auth,
    );
    _globalState.inFlightBroadcasts
        .putIfAbsent(nostrEvent.id, () => [])
        .add(broadcastState);
    void cleanupInFlightBroadcastState() {
      final states = _globalState.inFlightBroadcasts[nostrEvent.id];
      if (states == null) return;
      states.remove(broadcastState);
      if (states.isEmpty) {
        _globalState.inFlightBroadcasts.remove(nostrEvent.id);
      }
    }

    broadcastState.publishDoneFuture.then(
      (_) => cleanupInFlightBroadcastState(),
      onError: (_, _) => cleanupInFlightBroadcastState(),
    );

    if (mySaveToCache) {
      _eventStore.saveEvent(nostrEvent);
    }

    final cleanedSpecificRelays = specificRelays != null
        ? cleanRelayUrls(specificRelays.toList())
        : null;

    return _engine.handleEventBroadcast(
      nostrEvent: nostrEvent,
      signer: signer,
      specificRelays: cleanedSpecificRelays,
      broadcastState: broadcastState,
    );
  }

  /// Where [event] would be sent now if no relays were named, without sending
  /// it. Null without a pipeline or when routing has no answer.
  Future<BroadcastPlan?> plan(
    Nip01Event event, {
    AuthPolicy? auth,
    Iterable<Nip01Event> relatedEvents = const [],
  }) async => _pipeline?.plan(
    event: event,
    timeout: _timeout,
    auth: auth,
    relatedEvents: relatedEvents,
  );

  NdkBroadcastResponse _track(NdkBroadcastResponse response) {
    final eventId = response.publishEvent.id;
    _pipelineBroadcasts.update(
      eventId,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
    void untrack() {
      final left = (_pipelineBroadcasts[eventId] ?? 1) - 1;
      if (left > 0) {
        _pipelineBroadcasts[eventId] = left;
      } else {
        _pipelineBroadcasts.remove(eventId);
      }
    }

    response.deliveryDone.whenComplete(untrack).ignore();
    return response;
  }
}
