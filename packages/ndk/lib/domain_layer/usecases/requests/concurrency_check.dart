import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/global_state.dart';
import 'package:ndk_core/domain_layer/entities/ndk_request.dart';
import 'package:ndk_core/domain_layer/entities/relay_set.dart';
import 'package:ndk_core/domain_layer/entities/request_state.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/routing_policy.dart';

class ConcurrencyCheck {
  static final Expando<int> _policyIds = Expando();
  static int _lastPolicyId = 0;

  final GlobalState _globalState;

  ConcurrencyCheck(this._globalState);

  /// checks if the request is already served (based on filters) and if so adds the stream.
  /// returns true if the response stream got replaced \
  /// [routingPolicy] is what chooses the relays of the request, if anything does
  bool check(RequestState requestState, {RequestRoutingPolicy? routingPolicy}) {
    final hash = _hashRequest(requestState.request, routingPolicy);

    // check if its not already served
    if (!_globalState.inFlightRequests.containsKey(hash)) {
      // add to running requests
      _globalState.inFlightRequests[hash] = requestState;

      // register listener so inFlight entry gets removed
      requestState.controller.done.then(
        (value) => _globalState.inFlightRequests.remove(hash),
      );

      return false;
    }

    // add already running stream to duplicate request
    // When original stream ends, close the duplicate's controller
    final served = _globalState.inFlightRequests[hash]!;
    requestState.servedBy = served;
    requestState.controller
        .addStream(served.stream)
        .then((_) => requestState.controller.close());

    return true;
  }

  /// Two requests are only interchangeable when they also target the same
  /// relays in the same way, share the same lifetime and may be attributed to the same
  /// identity. Merging a subscription with a query kills one of them: the
  /// subscription would close on EOSE, or the query would await a stream that
  /// never ends. Merging across identities answers a request that asked to stay
  /// unattributable with what an authenticated one obtained.
  String _hashRequest(NdkRequest request, RequestRoutingPolicy? policy) {
    final jsonString = json.encode({
      'filters': _canonicalFilters(request.filters),
      'closeOnEOSE': request.closeOnEOSE,
      'explicitRelays': _sorted(request.explicitRelays),
      'hintedRelays': _sorted(request.hintedRelays),
      'auth': request.auth?.canonical,
      'desiredCoverage': request.desiredCoverage,
      'timeout': request.timeoutDuration?.inMicroseconds,
      'routingPolicy': policy == null ? null : _idOf(policy),
      'relaySet': _canonicalRelaySet(request.relaySet),
    });
    final bytes = utf8.encode(jsonString);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  static int _idOf(RequestRoutingPolicy policy) =>
      _policyIds[policy] ??= ++_lastPolicyId;

  Map<String, dynamic>? _canonicalRelaySet(RelaySet? relaySet) {
    if (relaySet == null) return null;
    return {
      'id': relaySet.id,
      'direction': relaySet.direction.name,
      'fallback': relaySet.fallbackToBootstrapRelays,
      'relays': {
        for (final url in relaySet.urls.toList()..sort())
          url: _sorted(
            relaySet.relaysMap[url]?.map((mapping) => mapping.pubKey),
          ),
      },
      'notCovered': _sorted(
        relaySet.notCoveredPubkeys.map((notCovered) => notCovered.pubKey),
      ),
    };
  }

  List<String>? _sorted(Iterable<String>? values) {
    if (values == null) return null;
    return values.toList()..sort();
  }

  /// Filters and their values are sets: `authors: [a, b]` and `authors: [b, a]`
  /// ask the same question, so they have to hash the same.
  List<String> _canonicalFilters(List<Filter> filters) {
    return filters
        .map((filter) => json.encode(_canonical(filter.toMap())))
        .toList()
      ..sort();
  }

  Map<String, dynamic> _canonical(Map<String, dynamic> map) {
    final keys = map.keys.toList()..sort();
    return {
      for (final key in keys)
        key: map[key] is List
            ? (List<dynamic>.from(map[key] as List)
                ..sort((a, b) => (a as Comparable).compareTo(b)))
            : map[key],
    };
  }
}
