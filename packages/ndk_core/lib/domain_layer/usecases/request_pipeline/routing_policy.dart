import 'dart:async';

import '../../entities/filter.dart';
import '../../entities/read_write.dart';
import '../../entities/relay_connection_key.dart';
import '../../entities/relay_set.dart';
import '../../entities/request_pipeline/request_pipeline_entities.dart';

/// Produces execution plans and completion contracts. No network I/O.
///
/// Routing is stream-first: one request owns one [route] stream which receives
/// the initial planning trigger plus every collector replan trigger. A policy
/// may answer asynchronously and may emit zero, one, or many plans per trigger.
abstract class RequestRoutingPolicy {
  Stream<PlanningOutput> route(Stream<PlanningInput> inputs);

  /// Convenience wrapper for callers that only need the initial plan.
  Future<ExecutionPlan> planOnce({
    required RequestDescriptor request,
    required CacheLookupResult cache,
    required RequestTrace trace,
  }) async {
    final output = route(
      Stream.value(
        InitialPlanningInput(request: request, cache: cache, trace: trace),
      ),
    );
    await for (final event in output) {
      if (event is PlanProduced) return event.plan;
    }
    throw StateError('RequestRoutingPolicy produced no initial plan');
  }

  /// Convenience wrapper for a single follow-up trigger.
  Future<ExecutionPlan?> replanOnce({
    required RequestDescriptor request,
    required ReplanRequest replanRequest,
    required RequestTrace trace,
  }) async {
    final output = route(
      Stream.value(
        ReplanPlanningInput(
          request: request,
          replan: replanRequest,
          trace: trace,
        ),
      ),
    );
    await for (final event in output) {
      if (event is PlanProduced) return event.plan;
    }
    return null;
  }
}

/// Former name of [RequestRoutingPolicy].
@Deprecated('Use RequestRoutingPolicy instead')
typedef RoutingPolicy = RequestRoutingPolicy;

/// Baseline routing policy:
/// - explicitRelays win, then a precomputed relaySet, then hintedRelays, then defaults.
/// - relaySet routing keeps the author/p-tag splitting from RelaySetsEngine.
/// - creates one indexed subrequest per target relay (1..N).
/// - attaches default completion contract based on request kind.
class SimpleRoutingPolicy extends RequestRoutingPolicy {
  final List<String> defaultRelays;
  int _versionSeq = 0;

  SimpleRoutingPolicy({required this.defaultRelays});

  List<String> _clean(Iterable<String>? urls) => (urls ?? const <String>[])
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList();

  List<String> _targets(RequestDescriptor request) {
    final explicit = _clean(request.explicitRelays);
    if (explicit.isNotEmpty) return explicit;
    final hinted = _clean(request.hintedRelays);
    if (hinted.isNotEmpty) return hinted;
    return _clean(defaultRelays);
  }

  bool _canCarry(RequestDescriptor request, String url) =>
      RelayConnectionKey.forAuth(url, request.auth) != null;

  /// Port of RelaySetsEngine.splitIntoRequests, producing one filter list per
  /// relay rather than mutating a RequestState.
  Map<String, List<Filter>> _relaySetFilters(RequestDescriptor request) {
    final set = request.relaySet!;
    final byUrl = <String, List<Filter>>{};

    void add(String url, Iterable<Filter> filters) {
      if (!_canCarry(request, url) || filters.isEmpty) return;
      byUrl.putIfAbsent(url, () => <Filter>[]).addAll(filters);
    }

    for (final filter in request.filters) {
      for (final entry in set.relaysMap.entries) {
        final url = entry.key;
        if (!_canCarry(request, url)) continue;
        final mappings = entry.value;

        if (mappings.isEmpty) {
          add(url, [filter.clone()]);
          continue;
        }

        if (filter.authors != null &&
            filter.authors!.isNotEmpty &&
            set.direction == RelayDirection.outbox) {
          final selected = filter.authors!
              .where(
                (pubkey) =>
                    mappings.any((m) => m.pubKey == pubkey) ||
                    set.notCoveredPubkeys.any((n) => n.pubKey == pubkey),
              )
              .toList();
          if (selected.isNotEmpty) {
            add(
              url,
              RelaySet.sliceFilterAuthors(filter.cloneWithAuthors(selected)),
            );
          }
          continue;
        }

        if (filter.pTags != null &&
            filter.pTags!.isNotEmpty &&
            set.direction == RelayDirection.inbox) {
          final selected = filter.pTags!
              .where(
                (pubkey) =>
                    mappings.any((m) => m.pubKey == pubkey) ||
                    set.notCoveredPubkeys.any((n) => n.pubKey == pubkey),
              )
              .toList();
          if (selected.isNotEmpty) {
            add(url, [filter.cloneWithPTags(selected)]);
          }
          continue;
        }

        if (filter.eTags != null && set.direction == RelayDirection.inbox) {
          add(url, [filter.clone()]);
        }
      }
    }

    if (byUrl.isEmpty && set.fallbackToBootstrapRelays) {
      for (final url in _clean(defaultRelays)) {
        if (!_canCarry(request, url)) continue;
        add(
          url,
          request.filters
              .expand((f) => RelaySet.sliceFilterAuthors(f))
              .toList(),
        );
      }
    }

    return byUrl;
  }

  List<PlannedSubrequest> _indexed(Map<String, List<Filter>> byUrl) {
    final total = byUrl.length;
    var index = 0;
    final plans = <PlannedSubrequest>[];
    for (final entry in byUrl.entries) {
      index++;
      plans.add(
        PlannedSubrequest(
          index: index,
          total: total,
          targetRelay: entry.key,
          filters: entry.value,
        ),
      );
    }
    return plans;
  }

  String _nextVersion(String requestId, {String? reason}) {
    _versionSeq++;
    final suffix = reason != null ? ':$reason' : '';
    return '$requestId:v$_versionSeq$suffix';
  }

  ExecutionPlan _initialPlan(InitialPlanningInput input) {
    Map<String, List<Filter>> byUrl;

    if (_clean(input.request.explicitRelays).isNotEmpty) {
      byUrl = {
        for (final url in _clean(input.request.explicitRelays))
          url: input.request.filters
              .expand((f) => RelaySet.sliceFilterAuthors(f))
              .toList(),
      };
    } else if (input.request.relaySet != null) {
      byUrl = _relaySetFilters(input.request);
    } else {
      byUrl = {
        for (final url in _targets(input.request))
          url: input.request.filters
              .expand((f) => RelaySet.sliceFilterAuthors(f))
              .toList(),
      };
    }

    final subrequests = _indexed(byUrl);
    final version = _nextVersion(input.request.requestId, reason: 'initial');
    final n = subrequests.length;

    final contract = input.request.kind == RequestKind.subscription
        ? CompletionContract.subscriptionDefault()
        : CompletionContract.queryDefault(expectedSubrequests: n);

    final plan = ExecutionPlan(
      planVersion: version,
      requestId: input.request.requestId,
      subrequests: subrequests,
      completionContract: contract,
    );

    input.trace.add('routing', 'RoutePlanned', {
      'planVersion': version,
      'targets': byUrl.keys.toList(),
      'n': n,
      'kind': input.request.kind.name,
      'cacheHits': input.cache.hitCount,
    });

    return plan;
  }

  @override
  Stream<PlanningOutput> route(Stream<PlanningInput> inputs) async* {
    await for (final input in inputs) {
      if (input is InitialPlanningInput) {
        yield PlanProduced(_initialPlan(input));
        continue;
      }

      if (input is ReplanPlanningInput) {
        // Baseline: no automatic follow-up strategy implemented. The contract
        // and collector keep the request open waiting for a follow-up; richer
        // policies may emit one or more PlanProduced events here (possibly
        // after awaiting routing data). Emitting PlanNotProduced makes the
        // "no plan" outcome observable in the trace and telemetry streams.
        input.trace.add('routing', 'ReplanRequestedNoPlan', {
          'reason': input.replan.reason,
          'fromPlanVersion': input.replan.fromPlanVersion,
        });
        yield PlanNotProduced(input.replan);
      }
    }
  }
}
