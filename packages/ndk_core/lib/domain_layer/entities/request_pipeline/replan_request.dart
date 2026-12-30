/// Request for routing policy to produce a follow-up plan.
class ReplanRequest {
  final String requestId;
  final String? fromPlanVersion;
  final String reason;
  final Object? context;

  /// 1-based index of the subrequest that failed, null when the request is not
  /// about a single one.
  final int? subrequestIndex;

  /// the relay of that subrequest
  final String? relayUrl;

  const ReplanRequest({
    required this.requestId,
    this.fromPlanVersion,
    required this.reason,
    this.context,
    this.subrequestIndex,
    this.relayUrl,
  });
}
