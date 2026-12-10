import 'package:ndk_cashu/ndk_cashu.dart';
import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

import '../requests/requests.dart';

/// Presents [Requests] as the port the Cashu use cases depend on.
class CashuRequestsAdapter implements CashuRequests {
  final Requests _requests;

  CashuRequestsAdapter(this._requests);

  @override
  Stream<Nip01Event> queryEvents({
    required Filter filter,
    Iterable<String>? explicitRelays,
    required Duration timeout,
  }) {
    return _requests
        .query(filter: filter, explicitRelays: explicitRelays, timeout: timeout)
        .stream;
  }
}
