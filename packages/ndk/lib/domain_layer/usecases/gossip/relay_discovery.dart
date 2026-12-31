import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/shared/logger/logger.dart';

import 'relay_associations.dart';
import 'relay_directory.dart';
import 'relay_list_events.dart';

/// Asks relays for relay lists, without going through any routing policy.
abstract interface class RelayListQuery {
  /// Asks exactly [relays] for the events of [pubkeys] with one of [kinds].
  ///
  /// The events are verified. The answer ends within [timeout].
  RelayListAnswer fetch({
    required List<String> pubkeys,
    required List<int> kinds,
    required Set<String> relays,
    required Duration timeout,
  });
}

/// A running [RelayListQuery].
class RelayListAnswer {
  /// verified events as they arrive, done once the query is over
  final Stream<Nip01Event> events;

  /// Whether every relay sent all it has. Completes once the query is over.
  final Future<bool> isComplete;

  /// ends the query early
  final void Function() cancel;

  /// Creates an answer.
  const RelayListAnswer({
    required this.events,
    required this.isComplete,
    required this.cancel,
  });
}

/// Refreshes relay lists from a fixed set of discovery relays.
///
/// Lookups that overlap share their queries. A query runs until it is
/// complete or its [timeout] is over, also when the lookups that started it no
/// longer wait: what arrives late is kept for later. The time, number and size
/// of queries are bounded, and each pubkey is only asked for again once its
/// last answer has aged.
class RelayDiscovery {
  final RelayListQuery _query;
  final RelayListStore _store;
  final Set<String> _discoveryRelays;
  final bool Function(String relayUrl) _isAllowed;
  final DateTime Function() _now;

  /// how many pubkeys one query asks for
  final int batchSize;

  /// how many queries run at once
  final int maxConcurrentQueries;

  /// how long a query may take, waiting for other queries included
  final Duration timeout;

  /// how long a list is used before asking for a newer one
  final Duration listMaxAge;

  /// how long the absence of a list is believed
  final Duration absenceMaxAge;

  /// how long to wait after a lookup without an answer
  final Duration failureBackoff;

  /// how many pubkeys to remember the last lookup of
  final int maxRemembered;

  final Map<_Key, _Batch> _running = {};
  final Queue<_Batch> _waiting = Queue();
  final LinkedHashMap<_Key, _Check> _checks = LinkedHashMap();
  int _active = 0;
  bool _isDisposed = false;

  /// Creates a discovery that asks [discoveryRelays] and keeps the lists it
  /// finds in [store].
  ///
  /// Relays that [isAllowed] refuses at the time of a lookup are left out.
  /// [batchSize] and [maxConcurrentQueries] are at least 1.
  RelayDiscovery({
    required this._query,
    required this._store,
    required Iterable<String> discoveryRelays,
    bool Function(String relayUrl)? isAllowed,
    DateTime Function()? now,
    int batchSize = 200,
    int maxConcurrentQueries = 2,
    this.timeout = const Duration(seconds: 5),
    this.listMaxAge = const Duration(hours: 6),
    this.absenceMaxAge = const Duration(minutes: 5),
    this.failureBackoff = const Duration(minutes: 1),
    this.maxRemembered = 10000,
  }) : _discoveryRelays = discoveryRelays
           .map(usableRelayUrl)
           .whereType<String>()
           .toSet(),
       _isAllowed = isAllowed ?? ((_) => true),
       batchSize = max(1, batchSize),
       maxConcurrentQueries = max(1, maxConcurrentQueries),
       _now = now ?? DateTime.now;

  /// When the relays last gave an answer about [pubkey], null if never.
  DateTime? checkedAt(String pubkey, {required bool contactLists}) =>
      _checks[(pubkey: pubkey, contactLists: contactLists)]?.answeredAt;

  /// Whether [list], which is null without one, is still good enough to use.
  ///
  /// It is not if the relays already gave a newer one, which happens when that
  /// one could not be stored or was lost since.
  bool isCurrent(
    String pubkey, {
    required bool contactLists,
    required RelayListVersion? list,
  }) {
    final check = _checks[(pubkey: pubkey, contactLists: contactLists)];
    if (check == null || _isOutdated(list, check.list)) return false;
    return _isWithin(
      check.answeredAt,
      list == null ? absenceMaxAge : listMaxAge,
    );
  }

  /// Looks for newer lists of [pubkeys] and returns the events found.
  ///
  /// Pubkeys that were asked for too recently are left out. Ends with what has
  /// arrived after [timeout], or as soon as [cancelled] completes. The queries
  /// go on after [cancelled] until [timeout], and what they find later is
  /// stored.
  Future<List<Nip01Event>> refresh(
    Set<String> pubkeys, {
    required bool contactLists,
    Future<void>? cancelled,
  }) async {
    if (_isDisposed) return const [];
    final relays = _discoveryRelays.where(_isAllowed).toSet();
    final due = {
      for (final pubkey in pubkeys)
        if (_mayAsk((pubkey: pubkey, contactLists: contactLists))) pubkey,
    };
    if (relays.isEmpty || due.isEmpty) return const [];

    final batches = _batchesFor(due, contactLists, relays);
    final over = Completer<bool>();
    void end({required bool timedOut}) {
      if (!over.isCompleted) over.complete(timedOut);
    }

    final timer = Timer(timeout, () => end(timedOut: true));
    unawaited(
      Future.wait(batches.map((batch) => batch.done.future))
          .then((_) => end(timedOut: false)),
    );
    final released = over.future.then((timedOut) {
      timer.cancel();
      for (final batch in batches) {
        _release(batch, timedOut: timedOut);
      }
    });
    await Future.any([
      released,
      if (cancelled != null) cancelled.then((_) {}, onError: (_, _) {}),
    ]);
    return [
      for (final batch in batches)
        for (final event in batch.events)
          if (due.contains(event.pubKey)) event,
    ];
  }

  /// Ends all queries, and with them the lookups that wait for them. No relay
  /// is asked from now on.
  void dispose() {
    _isDisposed = true;
    _waiting.clear();
    final batches = _running.values.toSet();
    _running.clear();
    for (final batch in batches) {
      batch.isWaiting ? batch.done.complete() : batch.abandon();
    }
  }

  Set<_Batch> _batchesFor(
    Set<String> pubkeys,
    bool contactLists,
    Set<String> relays,
  ) {
    final batches = <_Batch>{};
    final missing = <String>[];
    for (final pubkey in pubkeys) {
      final running = _running[(pubkey: pubkey, contactLists: contactLists)];
      if (running == null) {
        missing.add(pubkey);
      } else {
        batches.add(running);
      }
    }
    for (var start = 0; start < missing.length; start += batchSize) {
      final batch = _Batch(
        pubkeys: missing.skip(start).take(batchSize).toList(),
        contactLists: contactLists,
        relays: relays,
      );
      for (final key in batch.keys) {
        _running[key] = batch;
      }
      _waiting.add(batch);
      batches.add(batch);
    }
    for (final batch in batches) {
      batch.consumers++;
    }
    _startWaiting();
    return batches;
  }

  void _startWaiting() {
    while (_active < maxConcurrentQueries && _waiting.isNotEmpty) {
      _active++;
      unawaited(
        _run(_waiting.removeFirst()..isWaiting = false).whenComplete(() {
          _active--;
          _startWaiting();
        }),
      );
    }
  }

  void _release(_Batch batch, {required bool timedOut}) {
    batch.consumers--;
    if (batch.consumers > 0 || batch.done.isCompleted) return;
    batch.timedOut = timedOut;
    _forget(batch);
    if (_waiting.remove(batch)) {
      batch.done.complete();
    } else {
      batch.abandon();
    }
  }

  Future<void> _run(_Batch batch) async {
    var complete = false;
    try {
      complete = await _collect(batch);
    } catch (error, stackTrace) {
      Logger.log.w(
        () => 'relay list discovery failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
    final lists = groupRelayLists(
      batch.events,
      pubkeys: batch.pubkeys.toSet(),
      kinds: relayListKinds(contactLists: batch.contactLists),
    );
    await _save(lists);
    if (complete || !batch.abandoned.isCompleted || batch.timedOut) {
      _remember(batch, lists, complete: complete);
    }
    _forget(batch);
    batch.done.complete();
  }

  Future<bool> _collect(_Batch batch) async {
    final kinds = relayListKinds(contactLists: batch.contactLists);
    final maxEvents = batch.pubkeys.length * kinds.length * batch.relays.length;
    final pubkeys = batch.pubkeys.toSet();
    final answer = _query.fetch(
      pubkeys: batch.pubkeys,
      kinds: kinds,
      relays: batch.relays,
      timeout: timeout,
    );
    final ended = Completer<bool>();
    void end(bool intact) {
      if (!ended.isCompleted) ended.complete(intact);
    }

    var received = 0;
    final subscription = answer.events.listen(
      (event) {
        if (++received > maxEvents) return end(false);
        if (pubkeys.contains(event.pubKey) && kinds.contains(event.kind)) {
          batch.events.add(event);
        }
      },
      onError: (Object _) => end(false),
      onDone: () => end(true),
    );
    final intact = await Future.any([ended.future, batch.abandoned.future]);
    unawaited(subscription.cancel());
    if (!intact) {
      answer.isComplete.ignore();
      answer.cancel();
      return false;
    }
    return Future.any([answer.isComplete, batch.abandoned.future]);
  }

  Future<void> _save(Map<String, RelayListEvents> lists) async {
    if (lists.isEmpty) return;
    try {
      await _store
          .save([for (final list in lists.values) ...list.events])
          .timeout(timeout);
    } catch (error, stackTrace) {
      Logger.log.w(
        () => 'could not store relay lists',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _remember(
    _Batch batch,
    Map<String, RelayListEvents> lists, {
    required bool complete,
  }) {
    final now = _now();
    for (final key in batch.keys) {
      final list = lists[key.pubkey]
          ?.content(contactLists: key.contactLists)
          ?.version;
      final answered = complete || list?.evidence == RelayEvidence.nip65;
      final previous = _checks.remove(key);
      _checks[key] = _Check(
        askedAt: now,
        answeredAt: answered ? now : previous?.answeredAt,
        list: answered ? list : previous?.list,
      );
    }
    while (_checks.length > maxRemembered) {
      _checks.remove(_checks.keys.first);
    }
  }

  static bool _isOutdated(RelayListVersion? list, RelayListVersion? newest) {
    if (newest == null) return false;
    if (list == null) return true;
    return list.evidence == newest.evidence
        ? list.createdAt < newest.createdAt
        : list.evidence.index > newest.evidence.index;
  }

  void _forget(_Batch batch) {
    for (final key in batch.keys) {
      if (identical(_running[key], batch)) _running.remove(key);
    }
  }

  bool _mayAsk(_Key key) {
    final check = _checks[key];
    return check == null ||
        check.answeredAt == check.askedAt ||
        !_isWithin(check.askedAt, failureBackoff);
  }

  bool _isWithin(DateTime? moment, Duration maxAge) {
    if (moment == null) return false;
    final age = _now().difference(moment);
    return !age.isNegative && age < maxAge;
  }
}

typedef _Key = ({String pubkey, bool contactLists});

class _Check {
  final DateTime askedAt;
  final DateTime? answeredAt;

  final RelayListVersion? list;

  const _Check({
    required this.askedAt,
    required this.answeredAt,
    required this.list,
  });
}

class _Batch {
  final List<String> pubkeys;
  final bool contactLists;
  final Set<String> relays;
  final List<Nip01Event> events = [];
  final Completer<void> done = Completer();
  final Completer<bool> abandoned = Completer();
  int consumers = 0;
  bool isWaiting = true;
  bool timedOut = false;

  _Batch({
    required this.pubkeys,
    required this.contactLists,
    required this.relays,
  });

  Iterable<_Key> get keys =>
      pubkeys.map((pubkey) => (pubkey: pubkey, contactLists: contactLists));

  void abandon() {
    if (!abandoned.isCompleted) abandoned.complete(false);
  }
}
