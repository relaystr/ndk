import 'package:ndk_core/domain_layer/entities/auth_policy.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

/// A published event that did not go to everyone it is meant for, because the
/// inboxes of [recipients] are unknown.
class UnresolvedBroadcast {
  /// the event as sent
  final Nip01Event event;

  /// whose inboxes are unknown
  final Set<String> recipients;

  /// the identity the event may be attributed to
  final AuthPolicy? auth;

  /// events that help to find the recipients
  final List<Nip01Event> relatedEvents;

  /// whether the delivery of [event] is persisted, so that it is given up once
  /// that record is gone. Without one, finding an inbox persists it.
  final bool isTracked;

  /// Creates an entry.
  const UnresolvedBroadcast({
    required this.event,
    required this.recipients,
    this.auth,
    this.relatedEvents = const [],
    this.isTracked = true,
  });

  /// The same broadcast with only [recipients] left, tracked once [isTracked]
  /// or before.
  UnresolvedBroadcast withRecipients(
    Set<String> recipients, {
    bool isTracked = false,
  }) => UnresolvedBroadcast(
    event: event,
    recipients: recipients,
    auth: auth,
    relatedEvents: relatedEvents,
    isTracked: this.isTracked || isTracked,
  );
}

/// Remembers for a while which broadcasts to look for more inboxes for.
///
/// It is not persisted: a recipient whose inboxes stay unknown is no reason to
/// keep an event that is published.
class UnresolvedBroadcasts {
  /// how long to wait before each look
  static const List<Duration> delays = [
    Duration(minutes: 1),
    Duration(minutes: 5),
    Duration(minutes: 30),
  ];

  static const int _maxEntries = 1000;

  final DateTime Function() _now;
  final Map<String, (UnresolvedBroadcast, int looks, DateTime due)> _entries =
      {};

  /// Creates an empty collection.
  UnresolvedBroadcasts({this._now = DateTime.now});

  /// Remembers [broadcast], which was looked at [looks] times. It is forgotten
  /// after the last of the [delays], or when there are too many.
  void add(UnresolvedBroadcast broadcast, {int looks = 0}) {
    _entries.remove(broadcast.event.id);
    if (looks >= delays.length || broadcast.recipients.isEmpty) return;
    _entries[broadcast.event.id] = (
      broadcast,
      looks,
      _now().add(delays[looks]),
    );
    if (_entries.length > _maxEntries) _entries.remove(_entries.keys.first);
  }

  /// Removes and returns those to look at now, with how often that was done
  /// before.
  List<(UnresolvedBroadcast, int looks)> takeDue() {
    final now = _now();
    final due = [
      for (final (broadcast, looks, dueAt) in _entries.values)
        if (!dueAt.isAfter(now)) (broadcast, looks),
    ];
    for (final (broadcast, _) in due) {
      _entries.remove(broadcast.event.id);
    }
    return due;
  }

  /// Forgets all.
  void clear() => _entries.clear();
}
