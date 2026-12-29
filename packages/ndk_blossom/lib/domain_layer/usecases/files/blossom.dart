import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../../config/blossom_config.dart';

import 'package:ndk_core/shared/nips/nip01/bip340.dart';
import 'package:ndk_core/shared/logger/logger.dart';
import 'package:ndk_core/domain_layer/entities/account.dart';
import 'package:ndk_core/domain_layer/entities/auth_handler.dart';
import 'package:ndk_core/domain_layer/entities/auth_policy.dart';

import '../../entities/blob_upload_progress.dart';
import '../../entities/blossom_authorization.dart';
import '../../entities/blossom_blobs.dart';
import '../../entities/blossom_strategies.dart';

import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';

import '../../repositories/blossom.dart';
import '../../repositories/blossom_ports.dart';

import 'package:ndk_core/domain_layer/repositories/event_signer.dart';

import 'blossom_exceptions.dart';
import 'blossom_user_server_list.dart';

/// What one blossom operation does about its authorization, and the servers
/// it may talk to.
class _BlossomAuthPlan {
  final BlossomAuthorization authorization;

  /// the resolved servers, less those an [AuthHandler] kept an upfront
  /// authorization from
  final List<String> servers;

  const _BlossomAuthPlan(this.authorization, this.servers);
}

/// direct access usecase to blossom \
/// use files usecase for a more convinent way to manage files
class Blossom {
  /// kind for all most of blossom
  static const kBlossom = 24242;

  /// kind for reports NIP56
  static const int kReport = 1984;

  /// kind for blossom user server list
  static const kBlossomUserServerList = 10063;

  /// Regular expression to match SHA256 in URLs
  static final sha256Regex = RegExp(r'/([a-fA-F0-9]{64})(?:/|$)');

  final BlossomUserServerList _userServerList;
  final BlossomRepository _blossomImpl;
  final BlossomAccounts _accounts;
  final LocalEventSignerFactory _eventSignerFactory;
  final AuthHandler? _authHandler;

  Blossom({
    required BlossomUserServerList blossomUserServerList,
    required BlossomRepository blossomRepository,
    required this._accounts,
    required this._eventSignerFactory,
    this._authHandler,
  }) : _userServerList = blossomUserServerList,
       _blossomImpl = blossomRepository;

  /// The kind 24242 event an operation authorises itself with. Built when it
  /// is needed rather than when the call is made, so an event signed after a
  /// refusal is not already ageing.
  Nip01Event _blossomAuthEvent({
    required String content,
    required String pubkey,
    required String type,
    String? blobSha256,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    return Nip01Event(
      content: content,
      pubKey: pubkey,
      kind: kBlossom,
      createdAt: now,
      tags: [
        ["t", type],
        if (blobSha256 != null) ["x", blobSha256],
        ["expiration", "${now + BLOSSOM_AUTH_EXPIRATION.inSeconds}"],
      ],
    );
  }

  /// The logged-in account when an [AuthHandler] may agree to revealing it.
  /// Without one, an operation that names nobody reveals nobody.
  Account? _defaultAccount() => _authHandler != null && _accounts.canSign
      ? _accounts.getLoggedAccount()
      : null;

  Account _throwawayAccount() {
    final signer = _throwawaySigner();
    return Account(
      type: AccountType.privateKey,
      pubkey: signer.getPublicKey(),
      signer: signer,
    );
  }

  /// Whether [serverUrl] may see [pubkey]. A failing [AuthHandler] says no.
  Future<bool> _consent(String serverUrl, String pubkey) async {
    final handler = _authHandler;
    if (handler == null) return true;
    try {
      return await handler(serverUrl, pubkey);
    } catch (error, stackTrace) {
      Logger.log.w(
        () => "AuthHandler failed for $pubkey on $serverUrl",
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Turns the caller's intent into what the repository does about the
  /// `Authorization` header, and into the servers it may send it to.
  ///
  /// Without [auth], an operation that [authorisesByDefault] requires
  /// [_defaultAccount], or a throwaway key when there is none, and any other
  /// stays anonymous. [buildEvent] makes the kind 24242 event, because only the
  /// operation knows its `t` and `x` tags.
  ///
  /// Throws [BlossomAuthUnavailableException], before anything is sent, when
  /// [auth] requires an identity that cannot sign or that no server may see.
  Future<_BlossomAuthPlan> _planAuth({
    required AuthPolicy? auth,
    required bool authorisesByDefault,
    required String operation,
    required Nip01Event Function(String pubkey) buildEvent,
    required Future<List<String>> Function() resolveServers,
  }) async {
    final fallback = authorisesByDefault ? _defaultAccount() : null;
    final throwaway = auth == null && authorisesByDefault && fallback == null;
    final policy =
        auth ??
        (authorisesByDefault
            ? AuthPolicy.require(fallback ?? _throwawayAccount())
            : const AuthPolicy.never());

    switch (policy) {
      case AuthPolicyNever():
        return _BlossomAuthPlan(
          const BlossomAuthorization.none(),
          await resolveServers(),
        );

      case AuthPolicyRequire(:final account):
        if (!account.signer.canSign()) {
          throw BlossomAuthUnavailableException(account.pubkey, operation);
        }
        final servers = await resolveServers();
        final allowed = throwaway
            ? servers
            : await _serversAllowing(servers, account.pubkey);
        if (allowed.isEmpty) {
          throw BlossomAuthUnavailableException(account.pubkey, operation);
        }
        final signed = await account.signer.sign(buildEvent(account.pubkey));
        return _BlossomAuthPlan(BlossomAuthorization.upfront(signed), allowed);

      case AuthPolicyAllow(:final account):
        final servers = await resolveServers();
        // allow never promised a signature, so an account that cannot give one
        // behaves as never() rather than failing the operation
        if (!account.signer.canSign()) {
          return _BlossomAuthPlan(const BlossomAuthorization.none(), servers);
        }
        return _BlossomAuthPlan(
          BlossomAuthorization.onRefusal(
            () => account.signer.sign(buildEvent(account.pubkey)),
            consent: _authHandler == null
                ? null
                : (serverUrl) => _consent(serverUrl, account.pubkey),
          ),
          servers,
        );
    }
  }

  Future<List<String>> _serversAllowing(
    List<String> servers,
    String pubkey,
  ) async {
    if (_authHandler == null) return servers;
    final answers = await Future.wait(
      servers.map((serverUrl) => _consent(serverUrl, pubkey)),
    );
    return [
      for (var i = 0; i < servers.length; i++)
        if (answers[i]) servers[i],
    ];
  }

  /// The four read operations authorise the same way: a `get` event naming the
  /// blob, and anonymous unless the caller asked otherwise.
  Future<_BlossomAuthPlan> _readAuthPlan({
    required AuthPolicy? auth,
    required String sha256,
    required List<String>? serverUrls,
    required String? pubkeyToFetchUserServerList,
  }) => _planAuth(
    auth: auth,
    authorisesByDefault: false,
    operation: "get",
    buildEvent: (pubkey) => _blossomAuthEvent(
      content: "get",
      pubkey: pubkey,
      type: "get",
      blobSha256: sha256,
    ),
    resolveServers: () => _resolveReadServers(
      serverUrls: serverUrls,
      pubkeyToFetchUserServerList: pubkeyToFetchUserServerList,
    ),
  );

  /// Uploads, and the checks before them, authorise the same way: an `upload`
  /// event naming the blob, or a `media` one for [BUD-05].
  Future<_BlossomAuthPlan> _uploadAuthPlan({
    required AuthPolicy? auth,
    required String sha256,
    required bool media,
    required List<String>? serverUrls,
    required String? pubkeyToFetchUserServerList,
  }) {
    final authType = media ? "media" : "upload";
    return _planAuth(
      auth: auth,
      authorisesByDefault: true,
      operation: authType,
      buildEvent: (pubkey) => _blossomAuthEvent(
        content: authType,
        pubkey: pubkey,
        type: authType,
        blobSha256: sha256,
      ),
      resolveServers: () => _resolveWriteServers(
        serverUrls: serverUrls,
        explicitPubkey: pubkeyToFetchUserServerList,
        listOwner: auth?.account?.pubkey,
      ),
    );
  }

  /// The servers a write talks to: an explicit list, else an explicit pubkey's
  /// kind 10063 list, else the identity the policy names, else the logged-in
  /// account's.
  ///
  /// That last fallback applies even under [AuthPolicy.never]. Reading a
  /// public kind 10063 from relays tells the blossom servers nothing, and
  /// never() is a statement about the `Authorization` header, not about which
  /// nostr list may be read.
  Future<List<String>> _resolveWriteServers({
    required List<String>? serverUrls,
    required String? explicitPubkey,
    required String? listOwner,
  }) async {
    if (serverUrls != null) return serverUrls;

    final owner =
        explicitPubkey ?? listOwner ?? _accounts.getLoggedAccount()?.pubkey;
    if (owner == null) {
      throw Exception(
        "No server list to use: pass serverUrls, or "
        "pubkeyToFetchUserServerList, or an account in auth, or log in",
      );
    }

    final resolved = await _userServerList.getUserServerList(pubkeys: [owner]);
    if (resolved == null) {
      throw Exception("User has no server list");
    }
    return resolved;
  }

  /// The servers a read talks to. Unlike a write, a read is about somebody
  /// else's blob as often as not, so it never guesses.
  Future<List<String>> _resolveReadServers({
    required List<String>? serverUrls,
    required String? pubkeyToFetchUserServerList,
  }) async {
    if (serverUrls != null) return serverUrls;

    if (pubkeyToFetchUserServerList == null) {
      throw Exception(
        "pubkeyToFetchUserServerList is null and serverUrls is null",
      );
    }

    final resolved = await _userServerList.getUserServerList(
      pubkeys: [pubkeyToFetchUserServerList],
    );
    if (resolved == null) {
      throw Exception("User has no server list");
    }
    return resolved;
  }

  /// A fresh key, for something that has to be signed but names nobody.
  EventSigner _throwawaySigner() {
    final keyPair = Bip340.generatePrivateKey();
    return _eventSignerFactory.create(
      privateKey: keyPair.privateKey!,
      publicKey: keyPair.publicKey,
    );
  }

  /// Asks each server whether it would accept this upload, before any byte of
  /// the blob is sent [BUD-06]. Servers and authorization resolve as in
  /// [uploadBlob], so the answer is about the identity the upload will use.
  ///
  /// Only a hint: BUD-06 is optional, so a server without it answers something
  /// like 404, and an accepted check does not promise the upload.
  Future<List<BlobUploadCheck>> checkUpload({
    required String sha256,
    required int contentLength,
    String? contentType,
    List<String>? serverUrls,
    bool serverMediaOptimisation = false,
    AuthPolicy? auth,
    String? pubkeyToFetchUserServerList,
  }) async {
    final plan = await _uploadAuthPlan(
      auth: auth,
      sha256: sha256,
      media: serverMediaOptimisation,
      serverUrls: serverUrls,
      pubkeyToFetchUserServerList: pubkeyToFetchUserServerList,
    );

    return _blossomImpl.checkUpload(
      sha256: sha256,
      contentLength: contentLength,
      serverUrls: plan.servers,
      authorization: plan.authorization,
      contentType: contentType,
      mediaOptimisation: serverMediaOptimisation,
    );
  }

  /// upload a blob to the server
  /// if [serverUrls] is null, the userServerList is fetched from nostr. \
  /// if the pukey has no UserServerList (kind: 10063), throws an error \
  /// [strategy] is the upload strategy, default is mirrorAfterSuccess \
  /// [serverMediaOptimisation] is whether the server should optimise the media [BUD-05], IMPORTANT: the server hash will be different \
  /// [precomputedSha256] optional hex sha256 of [data]; if provided, skips local hashing. \
  /// Caller is responsible for correctness: a mismatched hash will cause the server to reject the upload.
  /// [auth] says which identity the upload may be attributed to, see
  /// [AuthPolicy]. Without it the upload authorises as the logged-in account
  /// on the servers an [AuthHandler] agrees to, or as a throwaway key when
  /// there is no handler or no account.
  ///
  /// Throws [BlossomAuthUnavailableException], before anything is sent, if
  /// [auth] requires an identity that cannot sign or no server may see.
  Future<List<BlobUploadResult>> uploadBlob({
    required Uint8List data,
    List<String>? serverUrls,
    String? contentType,
    UploadStrategy strategy = UploadStrategy.mirrorAfterSuccess,
    bool serverMediaOptimisation = false,
    AuthPolicy? auth,
    String? pubkeyToFetchUserServerList,
    String? precomputedSha256,
  }) async {
    /// sha256 of the data
    final dataSha256 = precomputedSha256 ?? sha256.convert(data).toString();

    final plan = await _uploadAuthPlan(
      auth: auth,
      sha256: dataSha256,
      media: serverMediaOptimisation,
      serverUrls: serverUrls,
      pubkeyToFetchUserServerList: pubkeyToFetchUserServerList,
    );

    final stream = _blossomImpl.uploadBlob(
      dataStreamFactory: () => Stream.value(data),
      contentLength: data.length,
      serverUrls: plan.servers,
      authorization: plan.authorization,
      contentType: contentType,
      strategy: strategy,
      mediaOptimisation: serverMediaOptimisation,
    );

    final done = await stream.last;

    return done.completedUploads;
  }

  /// Upload a blob from a file path
  /// For native platforms (Windows, macOS, Linux, Android, iOS): uses actual file system paths
  /// For web: prompts user to select a file using File System Access API (modern browsers)
  ///
  /// if [serverUrls] is null, the userServerList is fetched from nostr. \
  /// if the pubkey has no UserServerList (kind: 10063), throws an error \
  /// [strategy] is the upload strategy, default is mirrorAfterSuccess \
  /// [serverMediaOptimisation] is whether the server should optimise the media [BUD-05], IMPORTANT: the server hash will be different \
  /// [precomputedSha256] optional hex sha256 of the file; if provided, skips the [UploadPhase.hashing] phase entirely. \
  /// Caller is responsible for correctness: a mismatched hash will cause the server to reject the upload.
  /// [auth] says which identity the upload may be attributed to, see
  /// [AuthPolicy]. Without it the upload authorises as the logged-in account
  /// on the servers an [AuthHandler] agrees to, or as a throwaway key when
  /// there is no handler or no account.
  Stream<BlobUploadProgress> uploadBlobFromFile({
    required String filePath,
    List<String>? serverUrls,
    String? contentType,
    UploadStrategy strategy = UploadStrategy.mirrorAfterSuccess,
    bool serverMediaOptimisation = false,
    AuthPolicy? auth,
    String? pubkeyToFetchUserServerList,
    String? precomputedSha256,
  }) async* {
    String? fileHash = precomputedSha256;

    if (fileHash == null) {
      // Compute file hash without loading entire file into memory
      await for (final hashProgress in _blossomImpl.computeFileHash(filePath)) {
        yield BlobUploadProgress(
          currentServer: '',
          sentBytes: hashProgress.processedBytes,
          totalBytes: hashProgress.totalBytes,
          completedUploads: const [],
          phase: UploadPhase.hashing,
          progressPhase: hashProgress.progress,
        );

        if (hashProgress.isComplete && hashProgress.hash != null) {
          fileHash = hashProgress.hash;
        }
      }

      if (fileHash == null) {
        throw Exception('Failed to compute file hash');
      }
    }

    final plan = await _uploadAuthPlan(
      auth: auth,
      sha256: fileHash,
      media: serverMediaOptimisation,
      serverUrls: serverUrls,
      pubkeyToFetchUserServerList: pubkeyToFetchUserServerList,
    );

    yield* _blossomImpl.uploadBlobFromFile(
      filePath: filePath,
      serverUrls: plan.servers,
      authorization: plan.authorization,
      contentType: contentType,
      strategy: strategy,
      mediaOptimisation: serverMediaOptimisation,
    );
  }

  /// Mirror a blob from a blossom URL to specified servers using the blossom /mirror endpoint
  ///
  /// [blossomUrl] is the source URL of the blob to mirror (e.g., https://cdn.example.com/[sha256].jpg)
  ///   The URL must contain a 64-character SHA256 hash
  /// [targetServerUrls] is the list of servers to mirror the blob to
  /// [auth] says which identity the mirror may be attributed to, see
  /// [AuthPolicy]. Without it the mirror authorises as the logged-in account
  /// on the servers an [AuthHandler] agrees to, or as a throwaway key when
  /// there is no handler or no account.
  ///
  /// Throws an [Exception] if no SHA256 hash is detected in the URL
  Future<List<BlobUploadResult>> mirrorToServers({
    required Uri blossomUrl,
    required List<String> targetServerUrls,
    AuthPolicy? auth,
  }) async {
    // Extract sha256 from the URL
    final sha256Match = sha256Regex.firstMatch(blossomUrl.toString());
    if (sha256Match == null) {
      throw Exception(
        "No SHA256 hash detected in URL: ${blossomUrl.toString()}",
      );
    }

    final sha256 = sha256Match.group(1)!;

    final plan = await _planAuth(
      auth: auth,
      authorisesByDefault: true,
      operation: "upload",
      buildEvent: (pubkey) => _blossomAuthEvent(
        content: "upload",
        pubkey: pubkey,
        type: "upload",
        blobSha256: sha256,
      ),
      resolveServers: () async => targetServerUrls,
    );

    // Mirror to all target servers
    final results = await Future.wait(
      plan.servers.map(
        (serverUrl) => _blossomImpl.mirrorToServer(
          fileUrl: blossomUrl.toString(),
          serverUrl: serverUrl,
          sha256: sha256,
          authorization: plan.authorization,
        ),
      ),
    );

    return results;
  }

  /// Gets a blob by trying servers sequentially until success (fallback) \
  /// if [serverUrls] is null, the userServerList is fetched from nostr. \
  /// if the pukey has no UserServerList (kind: 10063), throws an error
  /// [auth] says which identity the download may be attributed to, see
  /// [AuthPolicy]. Without it the download stays anonymous.
  /// [maxBytes] is the most to accept from each server, whatever size it
  /// announces. If the blob is larger, throws [BlossomBlobTooLargeException].
  /// A server whose bytes do not hash to [sha256] is given up on like one that
  /// fails. Throws [BlossomHashMismatchException] if no other has the blob.
  Future<BlobResponse> getBlob({
    required String sha256,
    AuthPolicy? auth,
    List<String>? serverUrls,
    String? pubkeyToFetchUserServerList,
    int? maxBytes,
  }) async {
    final plan = await _readAuthPlan(
      auth: auth,
      sha256: sha256,
      serverUrls: serverUrls,
      pubkeyToFetchUserServerList: pubkeyToFetchUserServerList,
    );

    return _blossomImpl.getBlob(
      sha256: sha256,
      authorization: plan.authorization,
      serverUrls: plan.servers,
      maxBytes: maxBytes,
    );
  }

  /// Downloads a blob directly to a file path (without loading into memory)
  /// For native platforms (Windows, macOS, Linux, Android, iOS): uses actual file system paths
  /// For web: triggers browser download dialog to save the file
  ///
  /// if [serverUrls] is null, the userServerList is fetched from nostr. \
  /// if the pubkey has no UserServerList (kind: 10063), throws an error
  /// [auth] says which identity the download may be attributed to, see
  /// [AuthPolicy]. Without it the download stays anonymous.
  /// [maxBytes] is the most to accept from each server, whatever size it
  /// announces. If the blob is larger, throws [BlossomBlobTooLargeException].
  /// When a server fails or sends bytes that do not hash to [sha256], the next
  /// one is tried. Throws [BlossomHashMismatchException], leaving no file
  /// behind, if none has the blob and one sent other bytes.
  Future<void> downloadBlobToFile({
    required String sha256,
    required String outputPath,
    AuthPolicy? auth,
    List<String>? serverUrls,
    String? pubkeyToFetchUserServerList,
    int? maxBytes,
  }) async {
    final plan = await _readAuthPlan(
      auth: auth,
      sha256: sha256,
      serverUrls: serverUrls,
      pubkeyToFetchUserServerList: pubkeyToFetchUserServerList,
    );

    return _blossomImpl.downloadBlobToFile(
      sha256: sha256,
      outputPath: outputPath,
      authorization: plan.authorization,
      serverUrls: plan.servers,
      maxBytes: maxBytes,
    );
  }

  /// checks if the blob exists on the server without downloading, useful to check before streaming a video via url \
  /// if [serverUrls] is null, the userServerList is fetched from nostr. \
  /// if the pukey has no UserServerList (kind: 10063), throws an error
  ///
  /// returns the url of one server that has the blob e.g. https://myserver.com/hash.pdf \
  /// otherwise  throws an error
  /// [auth] says which identity the check may be attributed to, see
  /// [AuthPolicy]. Without it the check stays anonymous.
  Future<String> checkBlob({
    required String sha256,
    AuthPolicy? auth,
    List<String>? serverUrls,
    String? pubkeyToFetchUserServerList,
  }) async {
    final plan = await _readAuthPlan(
      auth: auth,
      sha256: sha256,
      serverUrls: serverUrls,
      pubkeyToFetchUserServerList: pubkeyToFetchUserServerList,
    );

    return _blossomImpl.checkBlob(
      sha256: sha256,
      authorization: plan.authorization,
      serverUrls: plan.servers,
    );
  }

  /// downloads a blob as a stream, useful for large files like videos \
  /// if [serverUrls] is null, the userServerList is fetched from nostr. \
  /// if the pukey has no UserServerList (kind: 10063), throws an error
  /// [auth] says which identity the download may be attributed to, see
  /// [AuthPolicy]. Without it the download stays anonymous.
  /// If the blob is larger than [maxBytes], fails with
  /// [BlossomBlobTooLargeException], either before returning or as an error of
  /// the stream. The stream never emits more than [maxBytes].
  /// When a server fails, or answers with something else than the range it was
  /// asked for, the next one is asked for the same range. The stream only fails
  /// if none gives it, with [BlossomRangeMismatchException] if one answered with
  /// something else.
  /// The stream fails with [BlossomHashMismatchException], before the last
  /// chunk, if the bytes do not hash to [sha256]. Chunks already emitted must
  /// then be thrown away.
  Future<Stream<BlobResponse>> getBlobStream({
    required String sha256,
    AuthPolicy? auth,
    List<String>? serverUrls,
    String? pubkeyToFetchUserServerList,
    int chunkSize = 1024 * 1024, // 1MB chunks,
    int? maxBytes,
  }) async {
    final plan = await _readAuthPlan(
      auth: auth,
      sha256: sha256,
      serverUrls: serverUrls,
      pubkeyToFetchUserServerList: pubkeyToFetchUserServerList,
    );

    return _blossomImpl.getBlobStream(
      sha256: sha256,
      authorization: plan.authorization,
      serverUrls: plan.servers,
      chunkSize: chunkSize,
      maxBytes: maxBytes,
    );
  }

  /// list the [pubkey] blobs \
  /// if [serverUrls] is null, the userServerList is fetched from nostr. \
  /// if the pukey has no UserServerList (kind: 10063), throws an error
  ///
  /// [auth] says which identity the listing may be attributed to, see
  /// [AuthPolicy]. Without it the listing authorises as the logged-in account
  /// on the servers an [AuthHandler] agrees to, since a server rarely lists a
  /// pubkey's blobs to a stranger, or as a throwaway key when there is no
  /// handler or no account.
  Future<List<BlobDescriptor>> listBlobs({
    required String pubkey,
    List<String>? serverUrls,
    AuthPolicy? auth,
    DateTime? since,
    DateTime? until,
  }) async {
    final plan = await _planAuth(
      auth: auth,
      authorisesByDefault: true,
      operation: "list",
      buildEvent: (owner) =>
          _blossomAuthEvent(content: "List Blobs", pubkey: owner, type: "list"),
      resolveServers: () async {
        final servers =
            serverUrls ??
            await _userServerList.getUserServerList(pubkeys: [pubkey]);
        if (servers == null) {
          throw Exception("User has no server list: $pubkey");
        }
        return servers;
      },
    );

    return _blossomImpl.listBlobs(
      pubkey: pubkey,
      since: since,
      until: until,
      serverUrls: plan.servers,
      authorization: plan.authorization,
    );
  }

  /// delete a blob
  /// if [serverUrls] is null, the userServerList is fetched from nostr. \
  /// if the pukey has no UserServerList (kind: 10063), throws an error
  /// [auth] says which identity the deletion may be attributed to, see
  /// [AuthPolicy]. Without it the deletion authorises as the logged-in
  /// account on the servers an [AuthHandler] agrees to, or as a throwaway key
  /// when there is no handler or no account.
  Future<List<BlobDeleteResult>> deleteBlob({
    required String sha256,
    List<String>? serverUrls,
    AuthPolicy? auth,
    String? pubkeyToFetchUserServerList,
  }) async {
    final plan = await _planAuth(
      auth: auth,
      authorisesByDefault: true,
      operation: "delete",
      buildEvent: (pubkey) => _blossomAuthEvent(
        content: "delete",
        pubkey: pubkey,
        type: "delete",
        blobSha256: sha256,
      ),
      resolveServers: () => _resolveWriteServers(
        serverUrls: serverUrls,
        explicitPubkey: pubkeyToFetchUserServerList,
        listOwner: auth?.account?.pubkey,
      ),
    );

    return _blossomImpl.deleteBlob(
      sha256: sha256,
      authorization: plan.authorization,
      serverUrls: plan.servers,
    );
  }

  /// Directly downloads a blob from the url, without blossom
  ///
  /// Throws [BlossomBlobTooLargeException] if it is larger than [maxBytes].
  Future<BlobResponse> directDownload({required Uri url, int? maxBytes}) {
    return _blossomImpl.directDownload(url: url, maxBytes: maxBytes);
  }

  /// Directly downloads a blob from the url to a file, without blossom
  ///
  /// Throws [BlossomBlobTooLargeException] if it is larger than [maxBytes],
  /// leaving no file behind.
  Future<void> directDownloadToFile({
    required Uri url,
    required String outputPath,
    int? maxBytes,
  }) {
    return _blossomImpl.directDownloadToFile(
      url: url,
      outputPath: outputPath,
      maxBytes: maxBytes,
    );
  }

  /// Reports a blob to the server
  /// [sha256] is the hash of the blob
  /// [eventId] is the event id where the blob was mentioned
  /// [reportType] is the type of report, e.g. malware @see nip56
  /// [reportMsg] is the message to send to the server
  /// [serverUrl] server url to report to
  ///
  /// returns the http status code of the rcv server
  /// [auth] says which identity signs the report, see [AuthPolicy]. The
  /// endpoint takes a signed event as its body, so there is nothing to
  /// withhold: [AuthPolicy.never] signs with a throwaway key, which is what an
  /// anonymous report is. Without [auth] the logged-in account signs if an
  /// [AuthHandler] agrees to [serverUrl], or a throwaway key when there is no
  /// handler or no account.
  ///
  /// Throws [BlossomAuthUnavailableException] if [auth] requires an identity
  /// that cannot sign, or the [AuthHandler] keeps a named one from [serverUrl].
  Future<int> report({
    required String sha256,
    required String eventId,
    required String reportType,
    required String reportMsg,
    required String serverUrl,
    AuthPolicy? auth,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    final EventSigner signer;
    switch (auth) {
      case null:
        final account = _defaultAccount();
        if (account == null) {
          signer = _throwawaySigner();
        } else if (await _consent(serverUrl, account.pubkey)) {
          signer = account.signer;
        } else {
          throw BlossomAuthUnavailableException(account.pubkey, "report");
        }

      case AuthPolicyNever():
        signer = _throwawaySigner();

      case AuthPolicyRequire(:final account):
        if (!account.signer.canSign() ||
            !await _consent(serverUrl, account.pubkey)) {
          throw BlossomAuthUnavailableException(account.pubkey, "report");
        }
        signer = account.signer;

      case AuthPolicyAllow(:final account):
        // allow never promised a signature, so an account that cannot give one
        // reports anonymously rather than as whoever happens to be logged in
        signer =
            account.signer.canSign() &&
                await _consent(serverUrl, account.pubkey)
            ? account.signer
            : _throwawaySigner();
    }

    final Nip01Event reportEvent = Nip01Event(
      content: reportMsg,
      pubKey: signer.getPublicKey(),
      kind: kReport,
      createdAt: now,
      tags: [
        ["x", sha256, reportType.toLowerCase()],
        ["e", eventId, reportType.toLowerCase()],
        ["server", serverUrl],
      ],
    );

    final signedReport = await signer.sign(reportEvent);

    return _blossomImpl.report(
      sha256: sha256,
      reportEvent: signedReport,
      serverUrl: serverUrl,
    );
  }
}
