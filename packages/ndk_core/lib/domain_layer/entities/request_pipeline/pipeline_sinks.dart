import 'coordinator_result.dart';

/// Sinks exposed to coordinator factory. Coordinator results are immediately
/// published to the pipeline's result stream by `RequestPipeline`.
class PipelineSinks {
  final void Function(CoordinatorResult result) pushResult;

  const PipelineSinks({required this.pushResult});
}
