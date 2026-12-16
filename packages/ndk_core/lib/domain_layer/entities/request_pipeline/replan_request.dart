/// Request for routing policy to produce a follow-up plan.
class ReplanRequest {
  final String requestId;
  final String? fromPlanVersion;
  final String reason;
  final Object? context;

  const ReplanRequest({
    required this.requestId,
    this.fromPlanVersion,
    required this.reason,
    this.context,
  });
}
