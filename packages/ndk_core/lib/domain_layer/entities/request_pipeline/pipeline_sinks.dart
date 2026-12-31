import '../auth_handler.dart';
import 'coordinator_result.dart';

/// Sinks exposed to coordinator factory. Coordinator results are immediately
/// published to the pipeline's result stream by `RequestPipeline`.
class PipelineSinks {
  final void Function(CoordinatorResult result) pushResult;

  /// The timeout of the request, null if it has none. A coordinator pauses it
  /// while the request waits on something other than the network.
  final TimeoutPausable? timeout;

  const PipelineSinks({required this.pushResult, this.timeout});
}
