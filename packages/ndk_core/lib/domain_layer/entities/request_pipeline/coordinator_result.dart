import '../nip_01_event.dart';

/// Kinds of results coming from coordinator, correlated to plan/subrequest.
enum CoordinatorResultKind {
  dispatched,
  event,
  eose,
  closed,
  notice,
  error,
  timeout,
  auth,
  notSent,
}

/// Indexed execution result from coordinator/relay pool.
class CoordinatorResult {
  final String requestId;
  final String planVersion;
  final int subrequestIndex; // 1-based
  final int subrequestTotal;
  final String relayUrl;
  final CoordinatorResultKind kind;
  final Nip01Event? event;
  final String? message;
  final Object? error;

  const CoordinatorResult({
    required this.requestId,
    required this.planVersion,
    required this.subrequestIndex,
    required this.subrequestTotal,
    required this.relayUrl,
    required this.kind,
    this.event,
    this.message,
    this.error,
  });
}
