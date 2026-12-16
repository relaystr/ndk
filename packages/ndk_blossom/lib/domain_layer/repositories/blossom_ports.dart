import 'package:ndk_core/domain_layer/entities/account.dart';
import 'package:ndk_core/domain_layer/entities/broadcast_state.dart';
import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

/// The accounts the Blossom use cases may act as.
///
/// Implemented by the host (see `package:ndk`), so this package never depends
/// on it.
abstract interface class BlossomAccounts {
  /// whether the logged-in account can sign, false when none is logged in
  bool get canSign;

  /// the logged-in account, null when none is
  Account? getLoggedAccount();
}

/// Reads and writes the kind 10063 user server list through the host.
abstract interface class BlossomRequests {
  /// queries relays and resolves to the events the filter matched
  Future<List<Nip01Event>> queryEvents({
    required Duration timeout,
    required Filter filter,
  });
}

/// Publishes events, such as the kind 10063 user server list, through the host.
abstract interface class BlossomBroadcast {
  /// publishes [event] and resolves with what each relay answered
  Future<List<RelayBroadcastResponse>> broadcastEvent(Nip01Event event);
}
