import 'dart:async';

import '../../entities/auth_handler.dart';

/// Runs a callback once an amount of time has passed, not counting pauses.
class PausableDeadline implements TimeoutPausable {
  final void Function() _onExpired;
  final Stopwatch _running = Stopwatch();

  Duration _left;
  Timer? _timer;
  int _pauses = 0;
  bool _started = false;
  bool _ended = false;

  /// creates a deadline that waits for [start]
  PausableDeadline(Duration duration, this._onExpired) : _left = duration;

  /// Starts the clock, or once every pause has resumed when paused already.
  void start() {
    if (_started || _ended) return;
    _started = true;
    if (_pauses == 0) _run();
  }

  /// Ends the deadline without running the callback.
  void cancel() {
    _ended = true;
    _timer?.cancel();
  }

  @override
  void pauseTimeout() {
    _pauses++;
    if (_pauses > 1 || !_started || _ended) return;
    _timer?.cancel();
    _running.stop();
    final left = _left - _running.elapsed;
    _left = left.isNegative ? Duration.zero : left;
  }

  @override
  void resumeTimeout() {
    if (_pauses == 0) return;
    _pauses--;
    if (_pauses == 0 && _started && !_ended) _run();
  }

  void _run() {
    _running
      ..reset()
      ..start();
    _timer = Timer(_left, () {
      _ended = true;
      _onExpired();
    });
  }
}
