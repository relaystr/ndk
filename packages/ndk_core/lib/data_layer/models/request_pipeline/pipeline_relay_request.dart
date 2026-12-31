import '../../../domain_layer/entities/auth_policy.dart';
import '../../../domain_layer/entities/filter.dart';
import '../../../domain_layer/entities/nip_01_event.dart';
import '../../../domain_layer/entities/relay_connection_key.dart';

/// One REQ executed by the request pipeline.
class PipelineRelayRequest {
  final String requestId;
  final String planVersion;
  final int subrequestIndex;
  final int subrequestTotal;
  final String wireId;
  final RelayConnectionKey key;
  final List<Filter> filters;
  final AuthPolicy? auth;

  /// Queries are considered ended on EOSE; subscriptions are not.
  final bool closeOnEose;

  final void Function(Nip01Event event, String relayUrl) onEvent;
  final void Function(String relayUrl) onEose;
  final void Function(String? message, String relayUrl) onClosed;
  final void Function(Object? error, String relayUrl) onError;

  /// True once nothing more is expected from the relay: it closed the request,
  /// it answered a query in full and was sent a CLOSE, or its connection is
  /// gone. Local teardown must not send another CLOSE.
  bool endedByRelay = false;

  /// True once its REQ went out, which a relay cannot answer before.
  bool sent = false;

  /// True if the connection was authenticated when the REQ last went out. An
  /// `auth-required` is then final.
  bool sentAuthenticated = false;

  PipelineRelayRequest({
    required this.requestId,
    required this.planVersion,
    required this.subrequestIndex,
    required this.subrequestTotal,
    required this.wireId,
    required this.key,
    required this.filters,
    required this.auth,
    required this.closeOnEose,
    required this.onEvent,
    required this.onEose,
    required this.onClosed,
    required this.onError,
  });

  String get relayUrl => key.url;
}
