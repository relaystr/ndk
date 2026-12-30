import 'coordinator_directive.dart';
import 'coordinator_result.dart';
import 'event_provenance.dart';
import 'execution_plan.dart';
import 'replan_request.dart';
import 'terminal_event.dart';

/// Input to the collector's stream-oriented state machine.
sealed class CollectorInput {
  const CollectorInput();
}

class AddPlanInput extends CollectorInput {
  final ExecutionPlan plan;
  final ReplanRequest? replan;

  const AddPlanInput(this.plan, {this.replan});
}

class CoordinatorResultInput extends CollectorInput {
  final CoordinatorResult result;

  const CoordinatorResultInput(this.result);
}

class ReplanNotProducedInput extends CollectorInput {
  final ReplanRequest request;

  const ReplanNotProducedInput(this.request);
}

class CancelInput extends CollectorInput {
  final String reason;

  const CancelInput(this.reason);
}

class TimeoutInput extends CollectorInput {
  final String reason;

  const TimeoutInput(this.reason);
}

/// Output from the collector's stream-oriented state machine.
sealed class CollectorOutput {
  const CollectorOutput();
}

class DeliverOutput extends CollectorOutput {
  final DeliverableEvent event;

  const DeliverOutput(this.event);
}

class DirectiveOutput extends CollectorOutput {
  final CoordinatorDirective directive;

  const DirectiveOutput(this.directive);
}

class ReplanRequestedOutput extends CollectorOutput {
  final ReplanRequest request;

  const ReplanRequestedOutput(this.request);
}

class TerminalOutput extends CollectorOutput {
  final TerminalEvent terminal;

  const TerminalOutput(this.terminal);
}
