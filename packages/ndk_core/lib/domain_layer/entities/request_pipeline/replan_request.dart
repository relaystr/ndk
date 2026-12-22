/// Request for routing policy to produce a follow-up plan for one failed
/// subrequest. A plan with several failed subrequests emits one request each.
class ReplanRequest {
  final String requestId;
  final String? fromPlanVersion;
  final String reason;

  /// Index of the failed subrequest in the plan [fromPlanVersion].
  final int subrequestIndex;

  /// Relay the failed subrequest targeted.
  final String relayUrl;

  const ReplanRequest({
    required this.requestId,
    this.fromPlanVersion,
    required this.reason,
    required this.subrequestIndex,
    required this.relayUrl,
  });
}
