import '../../entities/request_pipeline/request_pipeline_entities.dart';

/// Executes plans and emits indexed coordinator results. No completion logic.
abstract class RequestCoordinator {
  /// Optional hook for coordinators that need request metadata which is not
  /// duplicated on each plan (auth policy, close semantics, etc.).
  void registerRequest(RequestDescriptor request) {}

  Future<void> execute(ExecutionPlan plan);

  /// Ends the request on every relay. It may be called while [execute] is still
  /// running, which then must not send anything more.
  Future<void> teardown(String requestId, {String? reason});

  /// Releases request-lifetime resources (for example listeners registered with
  /// a shared pool). Called once after teardown; must be idempotent.
  void dispose() {}
}

/// Simple in-memory coordinator for tests/integration scaffolding.
/// Real implementation must drive relay pool/websockets and tag results with plan version + i/N.
class NoopRequestCoordinator implements RequestCoordinator {
  final void Function(CoordinatorResult result)? onResult;

  NoopRequestCoordinator({this.onResult});

  @override
  void registerRequest(RequestDescriptor request) {}

  @override
  Future<void> execute(ExecutionPlan plan) async {
    // No-op: real coordinator dispatches to relays and emits indexed results.
  }

  @override
  Future<void> teardown(String requestId, {String? reason}) async {}

  @override
  void dispose() {}
}
