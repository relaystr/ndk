import '../nip_01_event.dart';

/// Cache lookup summary sent to routing policy.
class CacheLookupResult {
  final List<Nip01Event> hits;
  final bool satisfiedByCache;

  const CacheLookupResult({
    required this.hits,
    this.satisfiedByCache = false,
  });

  int get hitCount => hits.length;
  bool get hasHits => hits.isNotEmpty;
}
