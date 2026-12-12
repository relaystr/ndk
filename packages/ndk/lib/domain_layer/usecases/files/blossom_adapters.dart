import 'package:ndk_blossom/ndk_blossom.dart';
import 'package:ndk_core/domain_layer/entities/account.dart';
import 'package:ndk_core/domain_layer/entities/broadcast_state.dart';
import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

import '../accounts/accounts.dart';
import '../broadcast/broadcast.dart';
import '../requests/requests.dart';

/// Presents [Accounts] as the port the Blossom use cases depend on.
class BlossomAccountsAdapter implements BlossomAccounts {
  final Accounts _accounts;

  BlossomAccountsAdapter(this._accounts);

  @override
  bool get canSign => _accounts.canSign;

  @override
  Account? getLoggedAccount() => _accounts.getLoggedAccount();
}

/// Presents [Requests] as the port the Blossom use cases depend on.
class BlossomRequestsAdapter implements BlossomRequests {
  final Requests _requests;

  BlossomRequestsAdapter(this._requests);

  @override
  Future<List<Nip01Event>> queryEvents({
    required Duration timeout,
    required Filter filter,
  }) => _requests.query(timeout: timeout, filter: filter).future;
}

/// Presents [Broadcast] as the port the Blossom use cases depend on.
class BlossomBroadcastAdapter implements BlossomBroadcast {
  final Broadcast _broadcast;

  BlossomBroadcastAdapter(this._broadcast);

  @override
  Future<List<RelayBroadcastResponse>> broadcastEvent(Nip01Event event) =>
      _broadcast.broadcast(nostrEvent: event).broadcastDoneFuture;
}
