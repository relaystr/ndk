import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

/// Relay access the Cashu use cases need, provided by the host.
abstract interface class CashuRequests {
  /// queries relays and emits the events the filter matched
  Stream<Nip01Event> queryEvents({
    required Filter filter,
    Iterable<String>? explicitRelays,
    required Duration timeout,
  });
}
