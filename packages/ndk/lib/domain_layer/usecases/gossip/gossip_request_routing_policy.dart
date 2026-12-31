import 'dart:math';

import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/read_write.dart';
import 'package:ndk_core/domain_layer/entities/relay_connection_key.dart';
import 'package:ndk_core/domain_layer/entities/request_pipeline/request_pipeline_entities.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/routing_policy.dart';

import 'gossip_context.dart';
import 'gossip_strategy.dart';
import 'keyed_filter.dart';
import 'relay_list_events.dart';
import 'routing_stream.dart';

/// Reads what users wrote from their outboxes, and what mentions them from
/// their inboxes.
///
/// Relays and relay sets named by the caller are used as they are. What cannot
/// be tied to a user, or to one without known relays, is asked from the hinted
/// relays, or from the fallback relays without hints. When a relay fails, others
/// take over for the users that are left with too few.
class GossipRequestRoutingPolicy extends RequestRoutingPolicy {
  /// where relays and referenced events are looked up
  final GossipContext context;

  /// how relays are picked
  final GossipStrategy strategy;

  /// how many relays of users one request may use, replacements included
  final int maxRelays;

  /// how long to look for relays before settling for the known ones
  final Duration lookupTimeout;

  /// Creates the policy.
  GossipRequestRoutingPolicy({
    required this.context,
    this.strategy = const DynamicStrategy(),
    this.maxRelays = 200,
    this.lookupTimeout = const Duration(seconds: 4),
  });

  @override
  Stream<PlanningOutput> route(Stream<PlanningInput> inputs) {
    final routing = _RequestRouting(this);
    return answerEach(
      inputs,
      (input, cancelled) => switch (input) {
        InitialPlanningInput() => routing.plan(input, cancelled),
        ReplanPlanningInput() => routing.replace(input, cancelled),
      },
    );
  }
}

typedef _Key = (RelayDirection direction, String pubkey);

class _Assignment {
  final Set<_Key> keys = {};
  bool hasRest = false;
}

class _RequestRouting {
  final GossipRequestRoutingPolicy _policy;
  List<KeyedFilter> _filters = const [];
  final Map<String, List<(String, _Assignment)>> _plans = {};
  final Map<_Key, Set<String>> _live = {};
  final Map<_Key, Set<String>> _tried = {};
  final Set<String> _used = {};
  final Set<String> _failed = {};

  _RequestRouting(this._policy);

  Future<PlanningOutput> plan(
    InitialPlanningInput input,
    Future<void> cancelled,
  ) async {
    final request = input.request;
    if (request.explicitRelays != null || request.relaySet != null) {
      return SimpleRoutingPolicy(defaultRelays: _policy.context.fallbackRelays)
          .route(Stream.value(input))
          .first;
    }
    final assignments = await _withinLimit(request, cancelled, (ended) async {
      _filters = [
        for (final filter in request.filters)
          await KeyedFilter.of(
            filter,
            knownEvents: _policy.context.knownEvents,
            ended: ended,
          ),
      ];
      return _assign(
        request,
        {
          for (final filter in _filters)
            for (final pubkey in filter.pubkeys) (filter.direction, pubkey),
        },
        coverage: _coverageOf(request),
        ended: ended,
      );
    });
    if (_filters.any((filter) => filter.rest.isNotEmpty)) {
      for (final url in _fallbackRelays(request)) {
        assignments.putIfAbsent(url, _Assignment.new).hasRest = true;
      }
    }
    return PlanProduced(
      _planOf(input, assignments, suffix: 'initial', event: 'GossipPlanned'),
    );
  }

  Future<PlanningOutput> replace(
    ReplanPlanningInput input,
    Future<void> cancelled,
  ) async {
    final ReplanPlanningInput(:request, :replan) = input;
    final failed = _plans[replan.fromPlanVersion]?.elementAtOrNull(
      (replan.subrequestIndex ?? 0) - 1,
    );
    if (failed == null) return PlanNotProduced(replan);

    final (failedRelay, assignment) = failed;
    _failed.add(failedRelay);
    for (final key in assignment.keys) {
      _live[key]?.remove(failedRelay);
    }
    final short = {
      for (final key in assignment.keys)
        if ((_live[key]?.length ?? 0) < _coverageOf(request)) key,
    };
    final assignments = short.isEmpty
        ? const <String, _Assignment>{}
        : await _withinLimit(
            request,
            cancelled,
            (ended) => _assign(
              request,
              short,
              coverage: 1,
              failedRelay: failedRelay,
              ended: ended,
            ),
          );
    if (assignments.isEmpty) {
      input.trace.add('routing', 'GossipNoReplacement', {
        'fromPlanVersion': replan.fromPlanVersion,
        'relay': failedRelay,
      });
      return PlanNotProduced(replan);
    }
    return PlanProduced(
      _planOf(
        input,
        assignments,
        suffix: 'followup',
        event: 'GossipReplaced',
        followUpTo: replan,
      ),
    );
  }

  Future<T> _withinLimit<T>(
    RequestDescriptor request,
    Future<void> cancelled,
    Future<T> Function(Future<void> ended) lookup,
  ) => withinLimit(
    lookupLimit(_policy.lookupTimeout, request.timeoutDuration),
    cancelled,
    lookup,
  );

  static int _coverageOf(RequestDescriptor request) =>
      max(1, request.desiredCoverage);

  static bool _canCarry(RequestDescriptor request, String relayUrl) =>
      RelayConnectionKey.forAuth(relayUrl, request.auth) != null;

  Future<Map<String, _Assignment>> _assign(
    RequestDescriptor request,
    Set<_Key> keys, {
    required int coverage,
    required Future<void> ended,
    String? failedRelay,
  }) async {
    final assignments = <String, _Assignment>{};
    void add(String url, _Key key) {
      assignments.putIfAbsent(url, _Assignment.new).keys.add(key);
      _tried.putIfAbsent(key, () => {}).add(url);
      _live.putIfAbsent(key, () => {}).add(url);
    }

    for (final direction in RelayDirection.values) {
      final pubkeys = {
        for (final (keyDirection, pubkey) in keys)
          if (keyDirection == direction) pubkey,
      };
      if (pubkeys.isEmpty) continue;
      final cover = await _policy.strategy.assign(
        _policy.context,
        ReadDemand(
          pubkeys: pubkeys,
          direction: direction,
          coverage: coverage,
          maxRelays: max(
            0,
            _policy.maxRelays - {..._used, ...assignments.keys}.length,
          ),
          usedRelays: {..._used, ...assignments.keys},
          accepts: (pubkey, url) =>
              _canCarry(request, url) &&
              !_failed.contains(url) &&
              !(_tried[(direction, pubkey)]?.contains(url) ?? false),
          failedRelay: failedRelay,
          ended: ended,
        ),
      );
      for (final MapEntry(key: url, value: assigned)
          in cover.assignments.entries) {
        for (final pubkey in assigned) {
          add(url, (direction, pubkey));
        }
      }
    }

    final stranded = keys.where((key) => _live[key]?.isEmpty ?? true).toList();
    for (final url in _fallbackRelays(request)) {
      for (final key in stranded) {
        if (!(_tried[key]?.contains(url) ?? false)) add(url, key);
      }
    }
    return assignments;
  }

  Iterable<String> _fallbackRelays(RequestDescriptor request) {
    final hinted = (request.hintedRelays ?? const <String>[])
        .map(usableRelayUrl)
        .nonNulls
        .where(_policy.context.isAllowed)
        .toSet();
    return (hinted.isEmpty ? _policy.context.fallbackRelays : hinted).where(
      (url) => _canCarry(request, url) && !_failed.contains(url),
    );
  }

  ExecutionPlan _planOf(
    PlanningInput input,
    Map<String, _Assignment> assignments, {
    required String suffix,
    required String event,
    ReplanRequest? followUpTo,
  }) {
    final request = input.request;
    final version = '${request.requestId}:v${_plans.length + 1}:$suffix';
    _plans[version] = [
      for (final MapEntry(key: url, value: assignment) in assignments.entries)
        (url, assignment),
    ];
    _used.addAll(assignments.keys);
    input.trace.add('routing', event, {
      'planVersion': version,
      'targets': assignments.keys.toList(),
      if (followUpTo != null) 'fromPlanVersion': followUpTo.fromPlanVersion,
    });
    return ExecutionPlan(
      planVersion: version,
      requestId: request.requestId,
      subrequests: [
        for (final (index, MapEntry(key: url, value: assignment))
            in assignments.entries.indexed)
          PlannedSubrequest(
            index: index + 1,
            total: assignments.length,
            targetRelay: url,
            filters: _filtersFor(assignment),
          ),
      ],
      completionContract: request.isSubscription
          ? CompletionContract.subscriptionDefault()
          : CompletionContract.queryDefault(
              expectedSubrequests: assignments.length,
            ),
      reason: followUpTo?.reason,
      followUpTo: followUpTo,
    );
  }

  List<Filter> _filtersFor(_Assignment assignment) => [
    for (final filter in _filters) ...[
      ...filter.forPubkeys([
        for (final (direction, pubkey) in assignment.keys)
          if (direction == filter.direction) pubkey,
      ]),
      if (assignment.hasRest) ...filter.rest,
    ],
  ];
}
