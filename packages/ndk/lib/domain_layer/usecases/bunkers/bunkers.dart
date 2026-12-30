import 'dart:async';
import 'dart:convert';

import 'package:ndk/domain_layer/usecases/bunkers/models/nostr_connect.dart';
import 'package:rxdart/rxdart.dart';

import '../../../data_layer/repositories/signers/nip46_event_signer.dart';

import 'package:ndk_core/domain_layer/repositories/event_signer.dart';

import 'models/bunker_request.dart';
import 'models/bunker_connection.dart';
import '../../entities/nip46_client_metadata.dart';
import '../../entities/request_response.dart';

import 'package:ndk_core/domain_layer/entities/filter.dart';
import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/entities/signer_request_cancelled_exception.dart';
import 'package:ndk_core/domain_layer/entities/signer_request_rejected_exception.dart';
import 'package:ndk_core/shared/logger/logger.dart';

import '../broadcast/broadcast.dart';
import '../requests/requests.dart';

/// Bunkers usecase that handles NIP-46 remote signing protocol operations
class Bunkers {
  final Broadcast _broadcast;
  final Requests _requests;
  final LocalEventSignerFactory _eventSignerFactory;

  Bunkers({
    required this._broadcast,
    required this._requests,
    required this._eventSignerFactory,
  });

  /// Connects to a bunker using a bunker URL (bunker://)
  /// authCallback is called with the auth URL if the bunker requires authentication
  ///
  /// Waits for the user without a limit, until [cancelSignal] completes.
  ///
  /// Throws a [SignerRequestRejectedException] when the bunker refuses the
  /// connection, and a [SignerRequestCancelledException] when [cancelSignal]
  /// completes first.
  Future<BunkerConnection?> connectWithBunkerUrl(
    String bunkerUrl, {
    Function(String)? authCallback,
    Nip46ClientMetadata? clientMetadata,
    Future<void>? cancelSignal,
  }) async {
    cancelSignal?.ignore();

    final uri = Uri.parse(bunkerUrl);
    if (uri.scheme != 'bunker') {
      throw ArgumentError('Invalid bunker URL scheme');
    }

    final remotePubkey = uri.host;
    final relays = uri.queryParametersAll['relay'] ?? [];
    final secret = uri.queryParameters['secret'];

    if (relays.isEmpty) {
      throw ArgumentError('At least one relay is required in bunker URL');
    }

    if (secret == null) {
      throw ArgumentError('Secret parameter is required in bunker URL');
    }

    final keyPair = _eventSignerFactory.generateKeyPair();

    final localEventSigner = _eventSignerFactory.create(
      privateKey: keyPair.$1,
      publicKey: keyPair.$2,
    );

    final requestedPerms = clientMetadata?.perms?.join(',') ?? '';
    final metadata = clientMetadata?.displayInfo ?? {};

    final request = BunkerRequest(
      method: SignerMethod.connect,
      params: [
        remotePubkey,
        secret,
        // an empty perms string keeps the metadata in fourth position (NIP-46)
        if (requestedPerms.isNotEmpty || metadata.isNotEmpty) requestedPerms,
        if (metadata.isNotEmpty) jsonEncode(metadata),
      ],
    );

    final encryptedRequest = await localEventSigner.encryptNip44(
      plaintext: jsonEncode(request),
      recipientPubKey: remotePubkey,
    );

    final requestEvent = Nip01Event(
      pubKey: localEventSigner.getPublicKey(),
      kind: BunkerRequest.kKind,
      tags: [
        ["p", remotePubkey],
      ],
      content: encryptedRequest!,
    );

    final signedEvent = await localEventSigner.sign(requestEvent);

    // Subscribe BEFORE broadcasting to avoid missing the response,
    // since NIP-46 uses ephemeral events (kind 24133)
    final subscription = _requests.subscription(
      explicitRelays: relays,
      filter: Filter(
        authors: [remotePubkey],
        kinds: [BunkerRequest.kKind],
        pTags: [localEventSigner.getPublicKey()],
        since: someTimeAgo(),
      ),
    );

    _broadcast.broadcast(nostrEvent: signedEvent, specificRelays: relays);

    return _waitForConnection(
      subscription: subscription,
      localEventSigner: localEventSigner,
      requestId: request.id,
      cancelSignal: cancelSignal,
      onResponse: (response, _) {
        if (response["id"] != request.id) return null;

        final result = response["result"];
        final error = response["error"];

        if (result == "auth_url") {
          if (error is String) authCallback?.call(error);
          return null;
        }

        if (error != null && error != "") {
          throw SignerRequestRejectedException(
            requestId: request.id,
            originalMessage: error.toString(),
          );
        }

        if (result != "ack" && result != secret) return null;

        return BunkerConnection(
          privateKey: keyPair.$1,
          remotePubkey: remotePubkey,
          relays: relays,
        );
      },
    );
  }

  /// Connects to a bunker using a nostr connect URL (nostrconnect://)
  /// authCallback is called with the auth URL if the bunker requires authentication
  ///
  /// Waits for the user without a limit, until [cancelSignal] completes.
  ///
  /// Throws a [SignerRequestCancelledException] when [cancelSignal] completes
  /// first.
  Future<BunkerConnection?> connectWithNostrConnect(
    NostrConnect nostrConnect, {
    Function(String)? authCallback,
    Future<void>? cancelSignal,
  }) async {
    final relays = nostrConnect.relays;
    final secret = nostrConnect.secret;

    if (relays.isEmpty) {
      throw ArgumentError('At least one relay is required in bunker URL');
    }

    final keyPair = nostrConnect.keyPair;
    final localEventSigner = _eventSignerFactory.create(
      privateKey: keyPair.privateKey!,
      publicKey: keyPair.publicKey,
    );

    final subscription = _requests.subscription(
      explicitRelays: relays,
      filter: Filter(
        kinds: [BunkerRequest.kKind],
        pTags: [localEventSigner.getPublicKey()],
        since: someTimeAgo(),
      ),
    );

    return _waitForConnection(
      subscription: subscription,
      localEventSigner: localEventSigner,
      requestId: subscription.requestId,
      cancelSignal: cancelSignal,
      onResponse: (response, remotePubkey) {
        if (response["result"] != secret) return null;

        return BunkerConnection(
          privateKey: keyPair.privateKey!,
          remotePubkey: remotePubkey,
          relays: relays,
        );
      },
    );
  }

  Future<BunkerConnection?> _waitForConnection({
    required NdkResponse subscription,
    required EventSigner localEventSigner,
    required String requestId,
    required Future<void>? cancelSignal,
    required BunkerConnection? Function(
      Map<String, dynamic> response,
      String remotePubkey,
    )
    onResponse,
  }) async {
    var isCancelled = false;
    void cancel(Object? _) => isCancelled = true;
    final cancellation = cancelSignal?.then(cancel, onError: cancel);

    var events = subscription.stream;
    if (cancellation != null) {
      events = events.takeUntil(cancellation.asStream());
    }

    try {
      await for (final event in events) {
        final response = await _decryptResponse(event, localEventSigner);
        if (isCancelled) break;
        if (response == null) continue;

        final connection = onResponse(response, event.pubKey);
        if (connection != null) return connection;
      }
    } finally {
      await _requests.closeSubscription(subscription.requestId);
    }

    if (isCancelled) throw SignerRequestCancelledException(requestId);
    return null;
  }

  Future<Map<String, dynamic>?> _decryptResponse(
    Nip01Event event,
    EventSigner localEventSigner,
  ) async {
    try {
      final content = await localEventSigner.decryptNip44(
        ciphertext: event.content,
        senderPubKey: event.pubKey,
      );
      final response = content == null ? null : jsonDecode(content);
      return response is Map<String, dynamic> ? response : null;
    } catch (error) {
      Logger.log.w(() => 'ignoring unreadable bunker response: $error');
      return null;
    }
  }

  int someTimeAgo({Duration duration = const Duration(minutes: 5)}) {
    return (DateTime.now().millisecondsSinceEpoch ~/ 1000) - duration.inSeconds;
  }

  /// Creates a simple signer that delegates to this bunker instance
  Nip46EventSigner createSigner(
    BunkerConnection connection, {
    Function(String)? authCallback,
  }) {
    return Nip46EventSigner(
      connection: connection,
      requests: _requests,
      broadcast: _broadcast,
      authCallback: authCallback,
      eventSignerFactory: _eventSignerFactory,
    );
  }
}
