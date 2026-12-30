import 'dart:async';

import 'package:rxdart/rxdart.dart';

import '../../../shared/helpers/relay_helper.dart';
import '../../../shared/logger/logger.dart';
import '../../entities/broadcast_pipeline/broadcast_pipeline_entities.dart';
import '../../entities/broadcast_state.dart';
import '../../entities/nip_01_event.dart';
import '../../entities/relay_publish_outcome.dart';

/// Accounts for every target of one broadcast and alone decides when it is done.
///
/// A broadcast is done once every target has an outcome and the routing policy
/// has answered every input, or earlier once the share of targets whose relay
/// answered reaches [considerDonePercent]. A rejection is an answer. Targets
/// without an outcome are then reported as pending, or as timed out once the
/// broadcast [end]ed, never as delivered.
///
/// [deliveryUpdates] go on after that, until the broadcast [end]s.
class BroadcastCollector {
  /// share of targets, from 0 to 1, whose answer completes the broadcast
  final double considerDonePercent;

  static const String _timeoutMessage = 'timed out waiting for the relay';
  static const RelayPublishOutcome _unanswered = RelayPublishOutcome(
    RelayPublishStatus.timedOut,
    message: _timeoutMessage,
  );

  final Set<String>? _permitted;
  final Map<String, BroadcastTarget> _targets = {};
  final Map<String, RelayPublishOutcome> _outcomes = {};
  final BehaviorSubject<List<RelayBroadcastResponse>> _updates =
      BehaviorSubject();
  final Completer<List<RelayBroadcastResponse>> _done = Completer();

  final BehaviorSubject<BroadcastDelivery> _deliveries = BehaviorSubject();
  final Completer<BroadcastDelivery?> _deliveryDone = Completer();
  final Set<SkippedBroadcastTarget> _skipped = {};
  final Set<String> _unresolvedRecipients = {};
  final Set<String> _leftOutRecipients = {};
  final Set<String> _unresolvedReferences = {};

  Nip01Event? _event;
  BroadcastPlanOrigin? _origin;
  bool _planningOpen = true;
  bool _ended = false;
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

  /// The same state with the reason for every target, also after [done].
  Stream<BroadcastDelivery> get deliveryUpdates => _deliveries.stream;

  /// The last of the [deliveryUpdates], null if nothing was planned.
  Future<BroadcastDelivery?> get deliveryDone => _deliveryDone.future;

  /// whether [done] has completed
  bool get isDone => _done.isCompleted;

  /// whether no outcome and no plan is awaited any more
  bool get isSettled =>
      _unansweredInputs == 0 && _outcomes.length == _targets.length;

  /// normalized urls of every relay registered so far
  Set<String> get attemptedRelays => _targets.keys.toSet();

  /// Tells what is sent, for the [deliveryUpdates].
  void eventSigned(Nip01Event event) => _event = event;

  /// Registers the targets of [plan] and returns the ones to send to: those not
  /// registered before. Nothing is returned once the broadcast is done.
  List<BroadcastTarget> planProduced(BroadcastPlan plan) {
    _answerInput();
    if (isDone) return const [];
    _origin ??= plan.origin;
    _unresolvedRecipients.addAll(plan.unresolvedRecipients);
    _leftOutRecipients.addAll(plan.leftOutRecipients);
    _unresolvedReferences.addAll(plan.unresolvedReferences);
    _skipped.addAll(plan.skipped);

    final added = <BroadcastTarget>[];
    for (final MapEntry(key: url, value: target) in plan.targets.entries) {
      if (_permitted?.contains(url) == false) {
        Logger.log.w(() => 'dropping $url, the caller did not permit it');
        _skipped.add(
          SkippedBroadcastTarget(url, BroadcastSkipReason.notPermitted),
        );
        continue;
      }
      if (_targets.containsKey(url)) continue;
      _targets[url] = target;
      added.add(target);
    }
    _skipped.removeWhere((skipped) => _targets.containsKey(skipped.relayUrl));
    _reportDelivery();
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
    if (_origin == null) {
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
    _reportDelivery();
    if (isDone) {
      _completeIfSettled();
      return false;
    }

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

  /// Ends the broadcast with the outcomes known so far. Nothing may be reported
  /// to this collector afterwards.
  void end() {
    if (_ended) return;
    _ended = true;
    _completeDelivery();
    if (!isDone) _complete();
  }

  /// Completes [done] with [error]. The stream of [updates] just closes.
  void fail(Object error, [StackTrace? stackTrace]) {
    if (isDone) return;
    Logger.log.w(() => 'broadcast failed: $error');
    _completeDelivery();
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
    if (!isSettled) return;
    _completeDelivery();
    if (!isDone) _complete();
  }

  void _completeDelivery() {
    if (_deliveryDone.isCompleted) return;
    _reportDelivery(isFinal: true);
    _deliveryDone.complete(_deliveries.valueOrNull);
    unawaited(_deliveries.close());
  }

  void _complete() {
    if (isSettled) _completeDelivery();
    final responses = _responses();
    _updates.add(responses);
    _done.complete(responses);
    unawaited(_updates.close());
  }

  void _reportDelivery({bool isFinal = false}) {
    final origin = _origin;
    if (origin == null || _deliveries.isClosed) return;
    _deliveries.add(
      BroadcastDelivery(
        event: _event,
        origin: origin,
        targets: [
          for (final MapEntry(key: url, value: target) in _targets.entries)
            BroadcastTargetDelivery(
              target,
              _outcomes[url] ?? (_ended ? _unanswered : null),
            ),
        ],
        skipped: _skipped,
        unresolvedRecipients: _unresolvedRecipients,
        leftOutRecipients: _leftOutRecipients,
        unresolvedReferences: _unresolvedReferences,
        isFinal: isFinal,
      ),
    );
  }

  List<RelayBroadcastResponse> _responses() => [
    for (final url in _targets.keys) _response(url, _outcomes[url]),
  ];

  bool _timedOut(RelayPublishOutcome? outcome) =>
      outcome == null ? _ended : outcome.status == RelayPublishStatus.timedOut;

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
    msg: outcome?.message ?? (_timedOut(outcome) ? _timeoutMessage : ''),
  );
}
