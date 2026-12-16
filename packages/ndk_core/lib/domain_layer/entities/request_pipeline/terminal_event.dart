/// Terminal outcome emitted by collector (single source of truth).
enum TerminalKind { completed, cancelled, failed, timedOut }

class TerminalEvent {
  final TerminalKind kind;
  final String? message;
  final Object? error;

  const TerminalEvent(this.kind, {this.message, this.error});
}
