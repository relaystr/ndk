import 'dart:async';

import 'package:rxdart/rxdart.dart';

import 'package:ndk_core/shared/logger/logger.dart';
import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

import 'package:ndk_core/domain_layer/entities/global_state.dart';
import 'package:ndk_core/domain_layer/entities/ndk_request.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/relay_request_outcome.dart';
import 'package:ndk_core/domain_layer/entities/request_state.dart';
import 'package:ndk_core/domain_layer/repositories/event_verifier.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/cache_stage.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/pipeline_auth.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/pipeline_connection_pool.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/pipeline_coordinator.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/request_pipeline.dart';
import 'package:ndk_core/domain_layer/entities/request_pipeline/request_pipeline_entities.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/routing_policy.dart';

import '../../entities/event_filter.dart';
import '../../entities/request_response.dart';
import '../../repositories/stores/event_store.dart';
import '../stream_response_cleaner/stream_response_cleaner.dart';
import 'concurrency_check.dart';
import 'event_store_cache_reader.dart';
import 'verified_event_cache.dart';
import 'verify_event_stream.dart';

/// Relays' view of one pipeline request, collapsed by relay URL for the public
/// [NdkResponse] outcomes API.
class _PipelineOutcomes {
  final Map<String, RelayRequestOutcome> _outcomes = {};
  final BehaviorSubject<Map<String, RelayRequestOutcome>> _subject =
      BehaviorSubject<Map<String, RelayRequestOutcome>>.seeded(
        const <String, RelayRequestOutcome>{},
      );

  Map<String, RelayRequestOutcome> get snapshot => Map.unmodifiable(_outcomes);

  Stream<Map<String, RelayRequestOutcome>> get stream => _subject.stream;

  bool get isClosed => _subject.isClosed;

  void update(String url, RelayRequestStatus status, {String? message}) {
    if (_subject.isClosed) return;
    final candidate = RelayRequestOutcome(status, message: message);
    final existing = _outcomes[url];
    // Keep the outcome that comes first in RelayRequestStatus, matching the
    // legacy RequestState collapse across multiple connections to one relay.
    if (existing != null &&
        existing.status != RelayRequestStatus.pending &&
        existing.status.index <= candidate.status.index) {
      return;
    }
    _outcomes[url] = candidate;
    _subject.add(snapshot);
  }

  void markTimedOut() {
    if (_subject.isClosed) return;
    var changed = false;
    for (final entry in _outcomes.entries.toList()) {
      if (entry.value.status == RelayRequestStatus.pending) {
        _outcomes[entry.key] = const RelayRequestOutcome(
          RelayRequestStatus.timedOut,
        );
        changed = true;
      }
    }
    if (changed) _subject.add(snapshot);
  }

  void close() {
    if (!_subject.isClosed) _subject.close();
  }
}

/// Adapts the event-driven request pipeline to NDK's public request contract.
///
/// The pipeline owns REQ/CLOSE and completion; this runner only translates
/// between [NdkRequest]/[NdkResponse] and pipeline models and keeps the
/// verification, cache-write, output-filter and relay-outcome behavior users
/// already rely on.
class PipelineRequestRunner {
  final GlobalState _globalState;
  final PipelineRelayPool _pool;
  final PipelineAuth _auth;
  final EventStore _eventStore;
  final EventVerifier _eventVerifier;
  final List<EventFilter> _eventOutFilters;
  final VerifiedEventMemCache _verifiedEventIds;

  final RequestRoutingPolicy _directPolicy;
  final RequestRoutingPolicy? _routingPolicy;

  late final RequestPipeline _pipeline;

  final Map<String, ({PipelineHandle handle, void Function() abort})> _running =
      {};
  final Map<String, _PipelineOutcomes> _outcomes = {};

  /// Creates a runner that lets [routingPolicy] choose the relays of requests
  /// that name neither relays nor a relay set. Without one these go to the
  /// hinted relays, or to [bootstrapRelays].
  PipelineRequestRunner({
    required this._globalState,
    required this._pool,
    required this._auth,
    required EventStore eventStore,
    required this._eventVerifier,
    required this._eventOutFilters,
    required this._verifiedEventIds,
    required List<String> bootstrapRelays,
    this._routingPolicy,
  }) : _eventStore = eventStore,
       _directPolicy = SimpleRoutingPolicy(defaultRelays: bootstrapRelays) {
    _pipeline = RequestPipeline(
      cacheStage: CacheStage(reader: EventStoreCacheReader(eventStore)),
      routingPolicy: _directPolicy,
      coordinatorFactory: (sinks, request) => PipelineCoordinator(
        pool: _pool,
        auth: _auth,
        sinks: sinks,
        onRelayOutcome: (requestId, key, filters, status, {message}) =>
            _outcomes[requestId]?.update(key.url, status, message: message),
      ),
      // Re-emit a repeated event when a new relay reports it. The public stream
      // deduplicates by id (StreamResponseCleaner), so the caller still sees one
      // event, while persistence records every relay that carried it.
      reEmitOnAdditionalSource: true,
    );
  }

  bool get hasActiveRequests => _running.isNotEmpty;

  RequestRoutingPolicy _policyFor(
    NdkRequest request,
    RequestRoutingPolicy? ofRequest,
  ) => request.explicitRelays != null || request.relaySet != null
      ? _directPolicy
      : ofRequest ?? _routingPolicy ?? _directPolicy;

  /// Runs [request]. [routingPolicy] takes precedence over the policy of this
  /// runner, but never over relays or a relay set the request names.
  NdkResponse run(NdkRequest request, {RequestRoutingPolicy? routingPolicy}) {
    final policy = _policyFor(request, routingPolicy);
    final state = RequestState(request);
    // The pipeline's collector owns timeout/terminal state. RequestState's own
    // timer would otherwise close the user stream without tearing down the
    // relay REQs or firing the request's timeout callbacks.
    state.cancelTimeout();

    // Match the legacy path: duplicate suppression applies to cache-backed
    // requests only. The public in-flight map is also used for closeSubscription,
    // even though the pipeline tracks the actual wire work.
    final replaced =
        request.cacheRead &&
        ConcurrencyCheck(_globalState).check(state, routingPolicy: policy);
    final outcomes =
        (replaced ? _outcomes[state.servedBy?.id] : null) ??
        _PipelineOutcomes();

    PipelineHandle? handle;
    // RxDart's doOnCancel observes cancellation of the user subscription even
    // though RequestState keeps its own internal listener on the subject.
    final publicStream = state.stream.doOnCancel(() {
      final current = handle;
      if (current != null && !current.isTerminal()) {
        unawaited(current.cancel());
      }
    });

    final response = NdkResponse(
      state.id,
      publicStream,
      relayOutcomes: () => outcomes.snapshot,
      relayOutcomesStream: () => outcomes.stream,
      relayOutcomesDone: state.controller.done.then((_) => outcomes.snapshot),
    );

    if (replaced) return response;
    _outcomes[request.id] = outcomes;
    _globalState.inFlightRequests[state.id] = state;

    final aborted = Completer<void>();
    void abort() {
      if (!aborted.isCompleted) aborted.complete();
      unawaited(state.controller.close());
    }

    void timeOut() {
      outcomes.markTimedOut();
      abort();
      request.timeoutCallback?.call();
      request.timeoutCallbackUserFacing?.call();
    }

    final networkInput = StreamController<Nip01Event>.broadcast();
    final cacheInput = StreamController<Nip01Event>.broadcast();

    final verifiedNetworkStream = VerifyEventStream(
      unverifiedStreamInput: networkInput.stream,
      eventVerifier: _eventVerifier,
      verifiedEventCache: _verifiedEventIds,
      cancelSignal: aborted.future,
    )();

    final preparedNetworkStream = _prepareNetworkStream(
      verifiedNetworkStream,
      writeToCache: request.cacheWrite,
    );

    StreamResponseCleaner(
      inputStreams: [preparedNetworkStream, cacheInput.stream],
      trackingSet: state.returnedIds,
      outController: state.controller,
      eventOutFilters: _eventOutFilters,
    )();

    final descriptor = RequestDescriptor(
      requestId: request.id,
      name: request.name,
      kind: request.closeOnEOSE ? RequestKind.query : RequestKind.subscription,
      filters: request.filters,
      explicitRelays: request.explicitRelays,
      hintedRelays: request.hintedRelays,
      relaySet: request.relaySet,
      cacheRead: request.cacheRead,
      cacheWrite: request.cacheWrite,
      closeOnEOSE: request.closeOnEOSE,
      timeoutDuration: request.timeoutDuration,
      desiredCoverage: request.desiredCoverage,
      auth: request.auth,
    );

    state.controller.done.then((_) {
      _globalState.inFlightRequests.remove(state.id);
      _running.remove(request.id);
      _outcomes.remove(request.id);
      outcomes.close();
      unawaited(state.networkController.close());
      unawaited(state.cacheController.close());
      Logger.log.d(() => 'pipeline req done: ${request.id}');
    });

    handle = _pipeline.start(
      descriptor,
      routingPolicy: policy,
      onTerminal: (terminal) => switch (terminal.kind) {
        TerminalKind.timedOut => timeOut(),
        TerminalKind.failed => outcomes.markTimedOut(),
        TerminalKind.cancelled => abort(),
        TerminalKind.completed => null,
      },
      delivered: state.controller.done,
      onDeliveryTimeout: timeOut,
    );
    _running[request.id] = (handle: handle, abort: abort);

    handle.stream.listen(
      (deliverable) {
        final target = deliverable.provenance.source == 'cache'
            ? cacheInput
            : networkInput;
        if (!target.isClosed) target.add(deliverable.event);
      },
      onDone: () {
        if (!networkInput.isClosed) unawaited(networkInput.close());
        if (!cacheInput.isClosed) unawaited(cacheInput.close());
      },
      onError: (Object error, StackTrace stack) {
        Logger.log.w(() => 'pipeline stream error for ${request.id}: $error');
        if (!networkInput.isClosed) unawaited(networkInput.close());
        if (!cacheInput.isClosed) unawaited(cacheInput.close());
      },
    );

    return response;
  }

  /// Closes a pipeline-owned request. Returns true when this runner handled it.
  Future<bool> close(String subId, {String? reason}) async {
    final running = _running[subId];
    if (running == null) return false;
    await running.handle.cancel();
    running.abort();
    return true;
  }

  Future<void> closeAll() async {
    final ids = _running.keys.toList();
    for (final id in ids) {
      await close(id, reason: 'closeAll');
    }
  }

  Stream<Nip01Event> _prepareNetworkStream(
    Stream<Nip01Event> verifiedNetworkStream, {
    required bool writeToCache,
  }) {
    if (!writeToCache) return verifiedNetworkStream;

    return verifiedNetworkStream
        .asyncMap((event) => _persistAndFilterVisibleNetworkEvent(event))
        .whereType<Nip01Event>();
  }

  Future<Nip01Event?> _persistAndFilterVisibleNetworkEvent(
    Nip01Event event,
  ) async {
    if (EventKindClassification.isEphemeralKind(event.kind)) return event;

    await _eventStore.saveEventIfAbsent(event);

    // ignore: deprecated_member_use
    if (event.sources.isNotEmpty) {
      await _eventStore.addEventSources(
        eventId: event.id,
        // ignore: deprecated_member_use
        relayUrls: event.sources.toSet(),
      );
    }

    if (event.kind == 5) return event;

    final visible = await _eventStore.loadEvents(ids: [event.id], limit: 1);
    return visible.any((candidate) => candidate.id == event.id) ? event : null;
  }
}
