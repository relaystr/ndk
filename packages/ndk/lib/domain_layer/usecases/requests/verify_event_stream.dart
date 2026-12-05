import 'package:rxdart/rxdart.dart';

import 'verified_event_cache.dart';

import 'package:ndk_core/shared/logger/logger.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_utils.dart';
import 'package:ndk_core/domain_layer/repositories/event_verifier.dart';

class VerifyEventStream {
  final Stream<Nip01Event> unverifiedStreamInput;
  final EventVerifier eventVerifier;
  final int maxConcurrent;

  /// When it completes, verification stops: events not verified yet are
  /// dropped instead of being verified for nobody.
  final Future<void>? cancelSignal;

  /// ids already checked. Defaults to a stream-local cache so duplicates
  /// delivered within this stream are deduped even without a shared one.
  final VerifiedEventMemCache _cache;

  bool _cancelled = false;
  int _received = 0;
  int _settled = 0;

  /// Whether every event received so far has been through verification.
  /// False while verifications are running, and for good once the stream was
  /// cancelled with events not verified yet: those were never delivered.
  bool get verifiedAllReceived => _settled == _received;

  /// How long verification may hold the thread before letting timers (the
  /// request timeout), UI frames and socket reads run.
  static const Duration _maxBusy = Duration(milliseconds: 10);
  final Stopwatch _sinceYield = Stopwatch()..start();
  Future<void> _turn = Future<void>.value();

  VerifyEventStream({
    required this.unverifiedStreamInput,
    required this.eventVerifier,
    this.maxConcurrent = 100,
    this.cancelSignal,
    VerifiedEventMemCache? verifiedEventCache,
  }) : _cache = verifiedEventCache ?? VerifiedEventMemCache();

  Stream<Nip01Event> call() {
    var verified = unverifiedStreamInput
        .doOnData((_) => _received++)
        .flatMap(
          (event) => Stream.fromFuture(_verifyEventDeduped(event)),
          maxConcurrent: maxConcurrent,
        );
    // cancelling flatMap clears the events it queued past maxConcurrent
    final cancel = cancelSignal;
    if (cancel != null) {
      cancel.then((_) => _cancelled = true);
      verified = verified.takeUntil(cancel.asStream());
    }
    return verified
        .where((event) => event?.validSig == true)
        .whereType<Nip01Event>() // filter nulls
        .shareReplay(maxSize: 1);
  }

  /// Hashing and verifying run on this thread on web, where there are no
  /// isolates. Buffered events arrive as a chain of microtasks, so without a
  /// break the request timeout, UI frames and socket reads could not run until
  /// every received event was verified.
  ///
  /// Events take turns one at a time, and a turn yields to the event loop
  /// once [_maxBusy] has passed since the last yield. Yielding on every event
  /// instead would cost each one a timer, which browsers clamp to 4ms.
  Future<void> _takeTurn() {
    final turn = _turn.then((_) async {
      if (_sinceYield.elapsed >= _maxBusy) {
        await Future<void>.delayed(Duration.zero);
        _sinceYield.reset();
      }
    });
    _turn = turn;
    return turn;
  }

  Future<Nip01Event?> _verifyEventDeduped(Nip01Event data) async {
    await _takeTurn();
    // events already handed out before the request was cancelled
    if (_cancelled) return null;
    try {
      return await _verify(data);
    } finally {
      _settled++;
    }
  }

  Future<Nip01Event?> _verify(Nip01Event data) async {
    // Never reuse verification state for an id that does not match the
    // incoming payload. This is intentionally done before signature lookup.
    if (!Nip01Utils.isIdValid(data)) {
      Logger.log.w(
        () => 'WARNING: Event with id ${data.id} has invalid event id',
      );
      return null;
    }

    // validSig is trusted internal provenance, but still seed the exact
    // id/signature pair so later network copies can be compared safely.
    if (data.validSig == true) {
      _cache.markVerified(data.id, data.sig);
      return data;
    }

    if (_cache.hasVerifiedSignature(data.id, data.sig)) {
      return data.copyWith(validSig: true);
    }

    final valid = await _cache.verifyOnce(data, eventVerifier);

    if (!valid) {
      Logger.log.w(
        () => 'WARNING: Event with id ${data.id} has invalid signature',
      );
      return null;
    }

    return data.copyWith(validSig: valid);
  }
}
