enum HookType { onData, onEmpty, onErr }

/// Hook outcome classification for completion purposes (policy-defined meaning).
enum HookCompletionDisposition { complete, nonComplete }

/// Control-flow decision a hook/collector path may request.
enum HookControlDecision { continueExecution, replan, stop }

/// Result of evaluating/applying a hook for one observation.
class HookOutcome {
  final HookType hookType;
  final HookCompletionDisposition disposition;
  final HookControlDecision control;
  final String? reason;
  final Object? followUpContext;

  const HookOutcome({
    required this.hookType,
    required this.disposition,
    this.control = HookControlDecision.continueExecution,
    this.reason,
    this.followUpContext,
  });

  const HookOutcome.complete(
    this.hookType, {
    this.control = HookControlDecision.continueExecution,
    this.reason,
    this.followUpContext,
  }) : disposition = HookCompletionDisposition.complete;

  const HookOutcome.nonComplete(
    this.hookType, {
    this.control = HookControlDecision.replan,
    this.reason,
    this.followUpContext,
  }) : disposition = HookCompletionDisposition.nonComplete;
}

/// Declarative per-hook-type done policy: how an outcome disposition affects completion.
class HookDonePolicy {
  /// Dispositions that count as complete for this hook type.
  final Set<HookCompletionDisposition> completingDispositions;

  /// If true, a non-complete outcome requires follow-up work (stack-like obligation).
  final bool requireFollowUpOnNonComplete;

  const HookDonePolicy({
    this.completingDispositions = const {HookCompletionDisposition.complete},
    this.requireFollowUpOnNonComplete = true,
  });

  bool isDispositionComplete(HookCompletionDisposition disposition) =>
      completingDispositions.contains(disposition);

  const HookDonePolicy.alwaysComplete()
    : completingDispositions = const {
        HookCompletionDisposition.complete,
        HookCompletionDisposition.nonComplete,
      },
      requireFollowUpOnNonComplete = false;
}

/// Overall completion criteria for a plan scope.
enum OverallDoneCriteria {
  /// Complete when all indexed subrequests accounted for and no hook outcomes are non-complete (or follow-ups resolved).
  allAccountedAndNoPendingFollowUp,

  /// Subscription stays open until explicit terminal (cancel/stop/timeout/failure policy).
  explicitTerminalOnly,
}

/// Completion contract attached by routing policy to a plan.
class CompletionContract {
  final Map<HookType, HookDonePolicy> hookPolicies;
  final OverallDoneCriteria overall;

  const CompletionContract({
    required this.hookPolicies,
    required this.overall,
  });

  HookDonePolicy policyFor(HookType type) =>
      hookPolicies[type] ?? const HookDonePolicy();

  factory CompletionContract.queryDefault({int expectedSubrequests = 1}) {
    return const CompletionContract(
      hookPolicies: {
        HookType.onData: HookDonePolicy.alwaysComplete(),
        HookType.onEmpty: HookDonePolicy.alwaysComplete(),
        // by default errors are non-complete and require follow-up/replan
        HookType.onErr: HookDonePolicy(
          completingDispositions: {HookCompletionDisposition.complete},
          requireFollowUpOnNonComplete: true,
        ),
      },
      overall: OverallDoneCriteria.allAccountedAndNoPendingFollowUp,
    );
  }

  factory CompletionContract.subscriptionDefault() {
    return const CompletionContract(
      hookPolicies: {
        HookType.onData: HookDonePolicy.alwaysComplete(),
        HookType.onEmpty: HookDonePolicy.alwaysComplete(),
        HookType.onErr: HookDonePolicy(
          completingDispositions: {HookCompletionDisposition.complete},
          requireFollowUpOnNonComplete: true,
        ),
      },
      overall: OverallDoneCriteria.explicitTerminalOnly,
    );
  }
}
