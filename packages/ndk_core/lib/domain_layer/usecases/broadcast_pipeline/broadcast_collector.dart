import 'dart:async';

import 'package:rxdart/rxdart.dart';

import '../../../shared/helpers/relay_helper.dart';
import '../../../shared/logger/logger.dart';
import '../../entities/broadcast_pipeline/broadcast_pipeline_entities.dart';
import '../../entities/broadcast_state.dart';
import '../../entities/relay_publish_outcome.dart';

/// Accounts for every target of one broadcast and alone decides when it is done.
///
/// A broadcast is done once every target has an outcome and the routing policy
/// has answered every input, or earlier once the share of targets whose relay
/// answered reaches [considerDonePercent]. A rejection is an answer. Targets
/// without an outcome are then reported as pending, or as timed out once the
/// broadcast [expire]d, never as delivered.
class BroadcastCollector {
  /// share of targets, from 0 to 1, whose answer completes the broadcast
  final double considerDonePercent;

  final Set<String>? _permitted;
  final Map<String, BroadcastTarget> _targets = {};
  final Map<String, RelayPublishOutcome> _outcomes = {};
  final BehaviorSubject<List<RelayBroadcastResponse>> _updates =
      BehaviorSubject();
  final Completer<List<RelayBroadcastResponse>> _done = Completer();

  bool _hasPlan = false;
  bool _planningOpen = true;
  bool _expired = false;
  int _unansweredInputs = 1;

  /// Creates a collector that waits for the answer to the initial input.
  ///
  /// With [explicitRelays], targets outside of them are dropped from any plan.
  BroadcastCollector({
    required this.considerDonePercent,
    Iterable<String>? explicitRelays,
  }) : _permitted = explicitRelays == null
           ? null
           : cleanRelayUrls(explicitRelays.toList()).toSet() {
    _done.future.ignore();
  }

  /// The state of all targets after each change. Relay failures are part of the
  /// list, never stream errors.
  Stream<List<RelayBroadcastResponse>> get updates => _updates.stream;

  /// The final list, or the error that kept the broadcast from being planned.
  Future<List<RelayBroadcastResponse>> get done => _done.future;

  /// whether [done] has completed
  bool get isDone => _done.isCompleted;

  /// whether no outcome and no plan is awaited any more
  bool get isSettled =>
      _unansweredInputs == 0 && _outcomes.length == _targets.length;

  /// normalized urls of every relay registered so far
  Set<String> get attemptedRelays => _targets.keys.toSet();

  /// Registers the targets of [plan] and returns the ones to send to: those not
  /// registered before. Nothing is returned once the broadcast is done.
  List<BroadcastTarget> planProduced(BroadcastPlan plan) {
    _answerInput();
    if (isDone) return const [];
    _hasPlan = true;

    final added = <BroadcastTarget>[];
    for (final MapEntry(key: url, value: target) in plan.targets.entries) {
      if (_permitted?.contains(url) == false) {
        Logger.log.w(() => 'dropping $url, the caller did not permit it');
        continue;
      }
      if (_targets.containsKey(url)) continue;
      _targets[url] = target;
      added.add(target);
    }
    _completeIfSettled();
    return added;
  }

  /// The routing policy has nothing to add for a failed target.
  void planNotProduced() {
    _answerInput();
    _completeIfSettled();
  }

  /// The routing policy will not answer any more. Without a plan the broadcast
  /// fails with [error].
  void planningEnded([Object? error, StackTrace? stackTrace]) {
    _planningOpen = false;
    _unansweredInputs = 0;
    if (!_hasPlan) {
      fail(
        error ?? StateError('the routing policy produced no plan'),
        stackTrace,
      );
      return;
    }
    _completeIfSettled();
  }

  /// Records what became of the target at [relayUrl]. Returns whether the
  /// routing policy must now be asked for a replacement, which it then has to
  /// answer before the broadcast can be done.
  bool resolve(String relayUrl, RelayPublishOutcome outcome) {
    if (!_targets.containsKey(relayUrl) || _outcomes.containsKey(relayUrl)) {
      return false;
    }
    _outcomes[relayUrl] = outcome;
    if (isDone) return false;

    if (_enoughAnswers) {
      _complete();
      return false;
    }
    final needsFollowUp = !outcome.isAccepted && _planningOpen;
    if (needsFollowUp) _unansweredInputs++;
    if (isSettled) {
      _complete();
    } else {
      _updates.add(_responses());
    }
    return needsFollowUp;
  }

  /// Ends the broadcast with the outcomes known so far.
  void expire() {
    if (isDone) return;
    _expired = true;
    _complete();
  }

  /// Ends the broadcast with [error]. The stream of [updates] just closes.
  void fail(Object error, [StackTrace? stackTrace]) {
    if (isDone) return;
    Logger.log.w(() => 'broadcast failed: $error');
    _done.completeError(error, stackTrace);
    unawaited(_updates.close());
  }

  bool get _enoughAnswers {
    if (considerDonePercent >= 1) return false;
    final answers = _outcomes.values.where(_isAnswer).length;
    return answers / _targets.length >= considerDonePercent;
  }

  void _answerInput() {
    if (_unansweredInputs > 0) _unansweredInputs--;
  }

  void _completeIfSettled() {
    if (!isDone && isSettled) _complete();
  }

  void _complete() {
    final responses = _responses();
    _updates.add(responses);
    _done.complete(responses);
    unawaited(_updates.close());
  }

  List<RelayBroadcastResponse> _responses() => [
    for (final url in _targets.keys) _response(url, _outcomes[url]),
  ];

  bool _timedOut(RelayPublishOutcome? outcome) => outcome == null
      ? _expired
      : outcome.status == RelayPublishStatus.timedOut;

  static bool _isAnswer(RelayPublishOutcome outcome) =>
      outcome.status == RelayPublishStatus.accepted ||
      outcome.status == RelayPublishStatus.rejected;

  RelayBroadcastResponse _response(
    String relayUrl,
    RelayPublishOutcome? outcome,
  ) => RelayBroadcastResponse(
    relayUrl: relayUrl,
    okReceived: outcome != null && _isAnswer(outcome),
    broadcastSuccessful: outcome?.isAccepted ?? false,
    msg:
        outcome?.message ??
        (_timedOut(outcome) ? 'timed out waiting for the relay' : ''),
  );
}
