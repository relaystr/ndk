import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

import '../../repositories/stores/event_store.dart';

/// Why [event] must not be sent any more, null when it still may.
///
/// A replaceable event is obsolete once [eventStore] holds the version that
/// supersedes it.
Future<String?> obsoleteBroadcastSkipReason(
  EventStore eventStore,
  Nip01Event event,
) async {
  if (!EventKindClassification.isReplaceableKind(event.kind)) return null;

  final dTag = event.getDtag();
  final visible = await eventStore.loadEvents(
    pubKeys: [event.pubKey],
    kinds: [event.kind],
    tags: EventKindClassification.isAddressableKind(event.kind) && dTag != null
        ? {
            'd': [dTag],
          }
        : null,
    limit: 1,
  );
  final isObsolete = visible.any((other) => _supersedes(other, event));
  return isObsolete ? 'obsolete replaceable event skipped' : null;
}

bool _supersedes(Nip01Event other, Nip01Event event) =>
    other.createdAt > event.createdAt ||
    other.createdAt == event.createdAt && other.id.compareTo(event.id) < 0;
