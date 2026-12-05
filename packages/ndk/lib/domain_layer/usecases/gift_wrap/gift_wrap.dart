import 'dart:convert';
import 'dart:math';

import 'package:ndk_core/data_layer/models/nip_01_event_model.dart';

import '../../entities/event_cache_records.dart';
import '../../entities/gift_wrap_unwrap_result.dart';

import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/domain_layer/repositories/event_signer.dart';
import 'package:ndk_core/domain_layer/repositories/event_verifier.dart';

import '../accounts/accounts.dart';
import '../decrypted_event_payloads/decrypted_event_payloads.dart';

class GiftWrap {
  static const int kSealEventKind = 13;
  static const int kGiftWrapEventkind = 1059;

  /// Ephemeral gift wrap (NIP-59). Same structure as [kGiftWrapEventkind], but
  /// relays MUST NOT store it, so it is suited to real-time delivery only.
  static const int kEphemeralGiftWrapEventKind = 21059;

  /// Alias matching the casing of [kGiftWrapEventkind] for consistency.
  static const int kEphemeralGiftWrapEventkind = kEphemeralGiftWrapEventKind;

  static const int _createdAtRandomizationWindowSeconds = 172800;
  static final Random _random = Random.secure();

  /// Whether [kind] is a gift wrap kind: regular (1059) or ephemeral (21059).
  static bool isGiftWrapKind(int kind) =>
      kind == kGiftWrapEventkind || kind == kEphemeralGiftWrapEventKind;

  static int _resolveWrapKind({required bool ephemeral, int? kind}) =>
      kind ?? (ephemeral ? kEphemeralGiftWrapEventKind : kGiftWrapEventkind);

  final Accounts accounts;
  final EventVerifier eventVerifier;
  final LocalEventSignerFactory eventSignerFactory;
  final DecryptedEventPayloads decryptedEventPayloads;

  GiftWrap({
    required this.accounts,
    required this.eventVerifier,
    required this.eventSignerFactory,
    required this.decryptedEventPayloads,
  });

  /// Returns the signer to use for signing operations.
  /// Uses [customSigner] if provided, otherwise falls back to logged-in account's signer.
  EventSigner _getSigner({EventSigner? customSigner}) {
    if (customSigner != null) {
      return customSigner;
    }
    final account = accounts.getLoggedAccount();
    if (account == null) {
      throw Exception("cannot sign without account or custom signer");
    }
    return account.signer;
  }

  /// converts a Nip01Event to a giftWrap Nip01Event \
  /// [rumor] the event you want to wrap \
  /// [recipientPubkey] the reciever of the rumor \
  /// [customSigner] optional signer to use instead of the logged-in account's signer \
  /// [ephemeral] when true, creates a kind:21059 ephemeral gift wrap instead of
  /// a regular kind:1059 one \
  /// [kind] optional explicit gift wrap kind; overrides [ephemeral] \
  /// [createdAt] optional explicit created_at timestamp for the gift wrap event otherwise  \
  /// randomizes created_at in the 2 days before the rumor's created_at \
  /// [returns] the wrapped event
  Future<Nip01Event> toGiftWrap({
    required Nip01Event rumor,
    required String recipientPubkey,
    EventSigner? customSigner,
    bool ephemeral = false,
    int? kind,
    int? createdAt,
  }) async {
    final sealCreatedAt = createdAt ?? _randomCreatedAtBefore(rumor.createdAt);

    final sealedRumor = await sealRumor(
      rumor: rumor,
      recipientPubkey: recipientPubkey,
      customSigner: customSigner,
      createdAt: sealCreatedAt,
    );

    final giftWrap = await wrapEvent(
      recipientPublicKey: recipientPubkey,
      sealEvent: sealedRumor,
      eventSignerFactory: eventSignerFactory,
      createdAt: createdAt,
      randomizeCreatedAtBefore: rumor.createdAt,
      ephemeral: ephemeral,
      kind: kind,
    );
    return giftWrap;
  }

  /// Unwraps a gift-wrapped event to retrieve the original rumor
  /// [giftWrap] the gift-wrapped event to unwrap
  /// [customSigner] optional signer to use instead of the logged-in account's signer
  /// [verifySignature] whether to verify the seal's signature (default: true)
  /// [returns] the original rumor event
  Future<Nip01Event> fromGiftWrap({
    required Nip01Event giftWrap,
    EventSigner? customSigner,
    bool verifySignature = true,
  }) async {
    if (!isGiftWrapKind(giftWrap.kind)) {
      throw Exception(
        "Event is not a gift wrap (kind:${GiftWrap.kGiftWrapEventkind} or ${GiftWrap.kEphemeralGiftWrapEventKind})",
      );
    }

    final sealEvent = await unwrapEvent(
      wrappedEvent: giftWrap,
      customSigner: customSigner,
    );
    final rumor = await unsealRumor(
      sealedEvent: sealEvent,
      customSigner: customSigner,
      verifySignature: verifySignature,
    );

    return rumor;
  }

  /// Attempts to unwrap a gift wrap using only cached decrypted payloads.
  ///
  /// Returns `null` when either the wrapped seal payload or the sealed rumor
  /// payload is not available in the decrypted payload sidecar cache.
  Future<Nip01Event?> tryFromGiftWrapFromCache({
    required Nip01Event giftWrap,
    EventSigner? customSigner,
    bool verifySignature = true,
  }) async {
    if (!isGiftWrapKind(giftWrap.kind)) {
      throw Exception(
        "Event is not a gift wrap (kind:${GiftWrap.kGiftWrapEventkind} or ${GiftWrap.kEphemeralGiftWrapEventKind})",
      );
    }

    final signer = _getSigner(customSigner: customSigner);
    final viewerPubKey = signer.getPublicKey();

    final cachedSealJson = await decryptedEventPayloads.loadCachedPlaintext(
      eventId: giftWrap.id,
      viewerPubKey: viewerPubKey,
    );
    if (cachedSealJson == null) {
      return null;
    }

    final Map<String, dynamic> sealJson = jsonDecode(cachedSealJson);
    final sealEvent = Nip01EventModel.fromJson(sealJson);

    if (verifySignature) {
      final isValid = await eventVerifier.verify(sealEvent);
      if (!isValid) {
        throw Exception("Seal event signature is invalid");
      }
    }

    final cachedRumorJson = await decryptedEventPayloads.loadCachedPlaintext(
      eventId: sealEvent.id,
      viewerPubKey: viewerPubKey,
    );
    if (cachedRumorJson == null) {
      return null;
    }

    final Map<String, dynamic> rumorJson = jsonDecode(cachedRumorJson);
    return Nip01EventModel.fromJson(rumorJson);
  }

  /// Unwraps a gift-wrapped event with signature verification information
  ///
  /// This method returns a [GiftWrapUnwrapResult] containing the seal, rumor,
  /// and verification status. Unlike [fromGiftWrap], this method does not throw
  /// exceptions for signature verification failures - instead, it returns the
  /// verification status in the result.
  ///
  /// [giftWrap] the gift-wrapped event to unwrap
  /// [customSigner] optional signer to use instead of the logged-in account's signer
  /// [returns] a [GiftWrapUnwrapResult] containing the seal, rumor, and verification status
  Future<GiftWrapUnwrapResult> fromGiftWrapWithInfo({
    required Nip01Event giftWrap,
    EventSigner? customSigner,
  }) async {
    if (!isGiftWrapKind(giftWrap.kind)) {
      throw Exception(
        "Event is not a gift wrap (kind:${GiftWrap.kGiftWrapEventkind} or ${GiftWrap.kEphemeralGiftWrapEventKind})",
      );
    }

    final isGiftWrapSignatureValid = await eventVerifier.verify(giftWrap);

    final sealEvent = await unwrapEvent(
      wrappedEvent: giftWrap,
      customSigner: customSigner,
    );

    // Always verify signature, but capture the result
    final isSealSignatureValid = await eventVerifier.verify(sealEvent);

    // Decrypt the rumor regardless of signature verification
    final rumor = await unsealRumor(
      sealedEvent: sealEvent,
      customSigner: customSigner,
      verifySignature: false, // Don't verify again
    );

    return GiftWrapUnwrapResult(
      isGiftWrapSignatureValid: isGiftWrapSignatureValid,
      isSealSignatureValid: isSealSignatureValid,
      giftWrap: giftWrap,
      seal: sealEvent,
      rumor: rumor,
    );
  }

  /// Creates a rumor (unsigned event)
  Future<Nip01Event> createRumor({
    String? customPubkey,
    required String content,
    required int kind,
    required List<List<String>> tags,
  }) async {
    final myPubkey = accounts.getPublicKey();

    final usedPubkey = customPubkey ?? myPubkey;

    if (usedPubkey == null) {
      throw Exception("cannot create crumor: no pubkey provided");
    }

    final Nip01Event rumor = Nip01Event(
      pubKey: usedPubkey,
      kind: kind,
      tags: tags,
      content: content,
    );

    return rumor;
  }

  /// Seals a rumor (creates a kind:13 event)
  ///
  /// [customSigner] optional signer to use instead of the logged-in account's signer
  Future<Nip01Event> sealRumor({
    required Nip01Event rumor,
    required String recipientPubkey,
    EventSigner? customSigner,
    int? createdAt,
  }) async {
    final signer = _getSigner(customSigner: customSigner);

    final encryptedContent = await signer.encryptNip44(
      plaintext: Nip01EventModel.fromEntity(rumor).toJsonString(),
      recipientPubKey: recipientPubkey,
    );

    if (encryptedContent == null) {
      throw Exception("encrypted content is null");
    }

    final sealEvent = Nip01Event(
      pubKey: signer.getPublicKey(),
      kind: kSealEventKind,
      tags: [],
      content: encryptedContent,
      createdAt: createdAt ?? _randomCreatedAtBefore(rumor.createdAt),
    );

    // Sign the seal event (required by NIP-59)
    final signedSeal = await signer.sign(sealEvent);

    return signedSeal;
  }

  /// Unseals a sealed event to retrieve the rumor
  ///
  /// [sealedEvent] the sealed event (kind:13) to unseal
  /// [customSigner] optional signer to use instead of the logged-in account's signer
  /// [verifySignature] whether to verify the seal's signature (default: true)
  /// [returns] the original rumor event
  ///
  /// Throws [Exception] if signature verification fails and verifySignature is true
  Future<Nip01Event> unsealRumor({
    required Nip01Event sealedEvent,
    EventSigner? customSigner,
    bool verifySignature = true,
  }) async {
    // Verify seal signature if requested
    if (verifySignature) {
      final isValid = await eventVerifier.verify(sealedEvent);
      if (!isValid) {
        throw Exception("Seal event signature is invalid");
      }
    }

    final signer = _getSigner(customSigner: customSigner);

    final decryptedRumorJson = await decryptedEventPayloads.loadOrDecrypt(
      event: sealedEvent,
      viewerPubKey: signer.getPublicKey(),
      scheme: DecryptedPayloadScheme.nip44,
      decrypt: () => signer.decryptNip44(
        ciphertext: sealedEvent.content,
        senderPubKey: sealedEvent.pubKey,
      ),
    );

    if (decryptedRumorJson == null) {
      throw Exception("Failed to decrypt seal");
    }

    // Parse the rumor event
    final Map<String, dynamic> rumorJson = jsonDecode(decryptedRumorJson);
    final rumor = Nip01EventModel.fromJson(rumorJson);

    return rumor;
  }

  /// wraps a sealed msg \
  /// [recipientPublicKey] the reciever of the rumor \
  /// [sealEvent] not wrapped event \
  /// [eventSignerFactory] factory to create event signers \
  /// [createdAt] exact created_at timestamp to use for the gift wrap \
  /// [randomizeCreatedAtBefore] randomizes created_at in the 2 days before this timestamp \
  /// [ephemeral] when true, creates a kind:21059 ephemeral gift wrap instead of
  /// a regular kind:1059 one \
  /// [kind] optional explicit gift wrap kind; overrides [ephemeral] \
  /// [returns] giftWrapEvent
  static Future<Nip01Event> wrapEvent({
    required String recipientPublicKey,
    required Nip01Event sealEvent,
    List<List<String>>? additionalTags,
    required LocalEventSignerFactory eventSignerFactory,
    int? createdAt,
    int? randomizeCreatedAtBefore,
    bool ephemeral = false,
    int? kind,
  }) async {
    final wrapKind = _resolveWrapKind(ephemeral: ephemeral, kind: kind);

    // Generate a random one-time-use keypair
    final ephemeralSigner = eventSignerFactory.createWithNewKeyPair();

    final encryptedSeal = await ephemeralSigner.encryptNip44(
      plaintext: Nip01EventModel.fromEntity(sealEvent).toJsonString(),
      recipientPubKey: recipientPublicKey,
    );

    if (encryptedSeal == null) {
      throw Exception("encryptedSeal is null");
    }

    final tags = <List<String>>[
      ['p', recipientPublicKey],
    ];

    // Add any additional tags if provided
    if (additionalTags != null) {
      tags.addAll(additionalTags);
    }

    final giftWrapCreatedAt =
        createdAt ??
        (randomizeCreatedAtBefore != null
            ? _randomCreatedAtBefore(randomizeCreatedAtBefore)
            : sealEvent.createdAt);

    // Create the gift wrap event with ephemeral keys
    final giftWrapEvent = Nip01Event(
      kind: wrapKind,
      content: encryptedSeal,
      tags: tags,
      createdAt: giftWrapCreatedAt,
      pubKey: ephemeralSigner.getPublicKey(),
    );

    final gWEventSigned = await ephemeralSigner.sign(giftWrapEvent);

    return gWEventSigned;
  }

  /// Unwraps a gift wrap to get the seal event
  ///
  /// [customSigner] optional signer to use instead of the logged-in account's signer
  Future<Nip01Event> unwrapEvent({
    required Nip01Event wrappedEvent,
    EventSigner? customSigner,
  }) async {
    final signer = _getSigner(customSigner: customSigner);

    final decryptedEventJson = await decryptedEventPayloads.loadOrDecrypt(
      event: wrappedEvent,
      viewerPubKey: signer.getPublicKey(),
      scheme: DecryptedPayloadScheme.giftWrap,
      decrypt: () => signer.decryptNip44(
        ciphertext: wrappedEvent.content,
        senderPubKey: wrappedEvent.pubKey,
      ),
    );

    if (decryptedEventJson == null) {
      throw Exception("Failed to decrypt gift wrap");
    }

    // Parse the seal event
    final Map<String, dynamic> sealJson = jsonDecode(decryptedEventJson);
    final event = Nip01EventModel.fromJson(sealJson);
    return event;
  }

  static int _randomCreatedAtBefore(int referenceCreatedAt) {
    return referenceCreatedAt -
        _random.nextInt(_createdAtRandomizationWindowSeconds) -
        1;
  }
}
