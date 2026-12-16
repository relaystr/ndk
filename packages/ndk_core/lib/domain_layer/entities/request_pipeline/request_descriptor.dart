import '../auth_policy.dart';
import '../filter.dart';
import '../relay_set.dart';

/// High-level request kind.
enum RequestKind { query, subscription }

/// Immutable normalized request input for the pipeline.
class RequestDescriptor {
  final String requestId;
  final String? name;
  final RequestKind kind;
  final List<Filter> filters;
  final Iterable<String>? explicitRelays;
  final Iterable<String>? hintedRelays;
  final RelaySet? relaySet;
  final bool cacheRead;
  final bool cacheWrite;
  final bool closeOnEOSE;
  final Duration? timeoutDuration;
  final int desiredCoverage;
  final AuthPolicy? auth;

  const RequestDescriptor({
    required this.requestId,
    required this.name,
    required this.kind,
    required this.filters,
    required this.explicitRelays,
    required this.hintedRelays,
    this.relaySet,
    required this.cacheRead,
    required this.cacheWrite,
    required this.closeOnEOSE,
    required this.timeoutDuration,
    required this.desiredCoverage,
    required this.auth,
  });

  bool get isSubscription => kind == RequestKind.subscription;
}
