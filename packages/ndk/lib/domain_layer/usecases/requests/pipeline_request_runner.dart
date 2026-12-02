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
import '../fetched_ranges/fetched_ranges.dart';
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
  FetchedRanges? _fetchedRanges;
  final void Function(
    RequestDescriptor descriptor,
    Map<String, int> oldestByRelay,
    Map<String, RelayRequestOutcome> outcomes,
  )
  _recordFetchedRanges;

  late final RequestPipeline _pipeline;

  final Map<String, PipelineHandle> _handles = {};
  final Map<String, _PipelineOutcomes> _outcomes = {};

  PipelineRequestRunner({
    required GlobalState globalState,
    required PipelineRelayPool pool,
    required PipelineAuth auth,
    required EventStore eventStore,
    required EventVerifier eventVerifier,
    required List<EventFilter> eventOutFilters,
    required VerifiedEventMemCache verifiedEventIds,
    required FetchedRanges? fetchedRanges,
    required List<String> bootstrapRelays,
    required void Function(
      RequestDescriptor descriptor,
      Map<String, int> oldestByRelay,
      Map<String, RelayRequestOutcome> outcomes,
    )
    recordFetchedRanges,
  }) : _globalState = globalState,
       _pool = pool,
       _auth = auth,
       _eventStore = eventStore,
       _eventVerifier = eventVerifier,
       _eventOutFilters = eventOutFilters,
       _verifiedEventIds = verifiedEventIds,
       _fetchedRanges = fetchedRanges,
       _recordFetchedRanges = recordFetchedRanges {
    _pipeline = RequestPipeline(
      cacheStage: CacheStage(reader: EventStoreCacheReader(eventStore)),
      routingPolicy: SimpleRoutingPolicy(defaultRelays: bootstrapRelays),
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

  bool get hasActiveRequests => _handles.isNotEmpty;

  set fetchedRanges(FetchedRanges? value) => _fetchedRanges = value;

  NdkResponse run(NdkRequest request) {
    final state = RequestState(request);
    // The pipeline's collector owns timeout/terminal state. RequestState's own
    // timer would otherwise close the user stream without tearing down the
    // relay REQs or firing the request's timeout callbacks.
    state.cancelTimeout();
    final outcomes = _PipelineOutcomes();
    _outcomes[request.id] = outcomes;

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

    // Match the legacy path: duplicate suppression applies to cache-backed
    // requests only. The public in-flight map is also used for closeSubscription,
    // even though the pipeline tracks the actual wire work.
    final replaced =
        request.cacheRead && ConcurrencyCheck(_globalState).check(state);
    if (replaced) {
      _outcomes.remove(request.id);
      outcomes.close();
      state.cancelTimeout();
      return response;
    }
    _globalState.inFlightRequests[state.id] = state;

    final networkInput = StreamController<Nip01Event>.broadcast();
    final cacheInput = StreamController<Nip01Event>.broadcast();
    final oldestNetworkEventByRelay = <String, int>{};

    final verifiedNetworkStream = VerifyEventStream(
      unverifiedStreamInput: networkInput.stream,
      eventVerifier: _eventVerifier,
      verifiedEventCache: _verifiedEventIds,
    )();

    final preparedNetworkStream = _prepareNetworkStream(
      verifiedNetworkStream,
      writeToCache: request.cacheWrite,
    );

    final trackedNetworkStream = _fetchedRanges == null
        ? preparedNetworkStream
        : preparedNetworkStream.map((event) {
            for (final source in event.sources) {
              final oldest = oldestNetworkEventByRelay[source];
              if (oldest == null || event.createdAt < oldest) {
                oldestNetworkEventByRelay[source] = event.createdAt;
              }
            }
            return event;
          });

    StreamResponseCleaner(
      inputStreams: [trackedNetworkStream, cacheInput.stream],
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
      if (_fetchedRanges != null) {
        _recordFetchedRanges(
          descriptor,
          oldestNetworkEventByRelay,
          outcomes.snapshot,
        );
      }
      _globalState.inFlightRequests.remove(state.id);
      _handles.remove(request.id);
      _outcomes.remove(request.id);
      outcomes.close();
      unawaited(state.networkController.close());
      unawaited(state.cacheController.close());
      Logger.log.d(() => 'pipeline req done: ${request.id}');
    });

    handle = _pipeline.start(
      descriptor,
      onTerminal: (terminal) {
        if (terminal.kind == TerminalKind.timedOut ||
            terminal.kind == TerminalKind.failed) {
          outcomes.markTimedOut();
        }
        if (terminal.kind == TerminalKind.timedOut) {
          request.timeoutCallback?.call();
          request.timeoutCallbackUserFacing?.call();
        }
      },
    );
    _handles[request.id] = handle;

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
    final handle = _handles.remove(subId);
    if (handle == null) return false;
    await handle.cancel();
    return true;
  }

  Future<void> closeAll() async {
    final ids = _handles.keys.toList();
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

    if (event.sources.isNotEmpty) {
      await _eventStore.addEventSources(
        eventId: event.id,
        relayUrls: event.sources.toSet(),
      );
    }

    if (event.kind == 5) return event;

    final visible = await _eventStore.loadEvents(ids: [event.id], limit: 1);
    return visible.any((candidate) => candidate.id == event.id) ? event : null;
  }
}
