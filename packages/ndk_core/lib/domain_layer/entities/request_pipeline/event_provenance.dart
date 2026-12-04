import '../nip_01_event.dart';

/// Provenance/source of an observed event.
class EventProvenance {
  final String source; // e.g. "cache" or relay url
  final String? planVersion;
  final int? subrequestIndex;
  final int? subrequestTotal;

  const EventProvenance({
    required this.source,
    this.planVersion,
    this.subrequestIndex,
    this.subrequestTotal,
  });
}

/// Event delivered towards dedup/user stream.
class DeliverableEvent {
  final Nip01Event event;
  final EventProvenance provenance;

  const DeliverableEvent({required this.event, required this.provenance});
}
