import 'dart:async';

import 'package:http/http.dart' as http;

import '../data_layer/repositories/wallets/wallets_repo_stub.dart';
import '../shared/net/user_agent.dart';

import 'package:ndk_core/data_layer/data_sources/http_request.dart';
import 'package:ndk_blossom/data_layer/repositories/blossom/blossom_impl.dart';
import 'package:ndk_blossom/ndk_blossom.dart';
import 'package:ndk_cashu/ndk_cashu.dart';

import '../data_layer/repositories/lnurl_http_impl.dart';
import '../data_layer/repositories/nip_05_http_impl.dart';

import 'package:ndk_core/data_layer/repositories/relay_info_http_impl.dart';
import 'package:ndk_core/data_layer/repositories/nostr_transport/websocket_client_nostr_transport_factory.dart';
import 'package:ndk_core/domain_layer/entities/global_state.dart';
import 'package:ndk_core/domain_layer/entities/connection_source.dart';
import 'package:ndk_core/domain_layer/entities/relay_connection_key.dart';
import 'package:ndk_core/domain_layer/usecases/broadcast_pipeline/broadcast_pipeline.dart';
import 'package:ndk_core/domain_layer/usecases/broadcast_pipeline/broadcast_routing_policy.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/pipeline_auth.dart';
import 'package:ndk_core/domain_layer/usecases/request_pipeline/pipeline_connection_pool.dart';

import '../domain_layer/entities/jit_engine_relay_connectivity_data.dart';

import 'package:ndk_core/domain_layer/entities/relay_connectivity.dart';

import '../domain_layer/entities/wallet/providers/nwc/nwc_wallet_provider.dart';
import '../domain_layer/entities/wallet/providers/lnurl/lnurl_wallet_provider.dart';
import '../domain_layer/entities/wallet/providers/bolt12/bolt12_wallet_provider.dart';
import '../domain_layer/entities/wallet/providers/lnbits/lnbits_wallet_provider.dart';
import '../domain_layer/repositories/lnurl_transport.dart';
import '../domain_layer/repositories/nip_05_repo.dart';
import '../domain_layer/repositories/wallets_repo.dart';
import '../domain_layer/usecases/accounts/accounts.dart';
import '../domain_layer/usecases/broadcast/broadcast.dart';
import '../domain_layer/usecases/broadcast/broadcast_sender.dart';
import '../domain_layer/usecases/broadcast/obsolete_broadcast.dart';
import '../domain_layer/usecases/broadcast/pending_broadcast_delivery.dart';
import '../domain_layer/usecases/bunkers/bunkers.dart';
import '../domain_layer/usecases/cache_eviction/cache_eviction_scheduler.dart';
import '../domain_layer/usecases/cache_read/cache_read.dart';
import '../domain_layer/usecases/cashu/cashu_adapters.dart';
import '../domain_layer/usecases/connectivity/connectivity.dart';
import '../domain_layer/usecases/decrypted_event_payloads/decrypted_event_payloads.dart';

import 'package:ndk_core/domain_layer/usecases/engines/network_engine.dart';

import '../domain_layer/usecases/files/blossom_adapters.dart';
import '../domain_layer/usecases/follows/follows.dart';
import '../domain_layer/usecases/gift_wrap/gift_wrap.dart';
import '../domain_layer/usecases/jit_engine/jit_engine.dart';
import '../domain_layer/usecases/lists/lists.dart';
import '../domain_layer/usecases/lnurl/lnurl.dart';
import '../domain_layer/usecases/metadatas/metadatas.dart';
import '../domain_layer/usecases/nip05/nip_05.dart';
import '../domain_layer/usecases/dms/dms.dart';
import '../domain_layer/usecases/gossip/gossip_adapters.dart';
import '../domain_layer/usecases/gossip/gossip_broadcast_routing_policy.dart';
import '../domain_layer/usecases/gossip/gossip_context.dart';
import '../domain_layer/usecases/gossip/gossip_request_routing_policy.dart';
import '../domain_layer/usecases/nip77/nip77.dart';
import '../domain_layer/usecases/nwc/nwc.dart';
import '../domain_layer/usecases/proof_of_work/proof_of_work.dart';

import 'package:ndk_core/domain_layer/usecases/relay_manager.dart';

import '../domain_layer/usecases/relay_sets/relay_sets.dart';
import '../domain_layer/usecases/relay_sets_engine.dart';
import '../domain_layer/usecases/requests/pipeline_request_runner.dart';
import '../domain_layer/usecases/requests/requests.dart';
import '../domain_layer/usecases/search/search.dart';
import '../domain_layer/usecases/software/software.dart';
import '../domain_layer/usecases/ta/trusted_assertions.dart';
import '../domain_layer/usecases/user_relay_lists/user_relay_lists.dart';
import '../domain_layer/usecases/wallets/wallets.dart';
import '../domain_layer/usecases/zaps/zaps.dart';

import 'package:ndk_core/shared/helpers/relay_helper.dart';
import 'package:ndk_core/shared/logger/logger.dart';

import 'ndk_config.dart';

/// this class is used to inject all the dependencies \
/// its like playing lego ;)
class Initialization {
  final NdkConfig _ndkConfig;
  final GlobalState _globalState;

  /// data sources

  final HttpRequestDS _httpRequestDS = HttpRequestDS(http.Client());

  /// repositories with no dependencies

  late final WebSocketClientNostrTransportFactory
  _webSocketNostrTransportFactory;

  /// Standalone transport/auth stack shared by the request and broadcast
  /// pipelines. These are null on the legacy path and never share state with
  /// [relayManager].
  PipelineRelayPool? _pipelineRelayPool;
  PipelineAuth? _pipelineAuth;
  BroadcastPipeline? _broadcastPipeline;

  final Map<AttachableGossipContext, GossipServices> _attachedGossip = {};

  late final Set<String> _ignoredRelays = cleanRelayUrls(
    _ndkConfig.ignoreRelays,
  ).toSet();

  /// state obj

  /// use cases

  late RelayManager relayManager;
  late CacheRead cacheRead;
  late Requests requests;
  late Accounts accounts;
  late Bunkers bunkers;
  late Follows follows;
  late Metadatas metadatas;
  late UserRelayLists userRelayLists;
  late Lists lists;
  late RelaySets relaySets;
  late Broadcast broadcast;
  late PendingBroadcastDelivery pendingBroadcastDelivery;
  late Nwc nwc;
  late Zaps zaps;
  late Lnurl lnurl;
  late Files files;
  late Blossom blossom;
  late BlossomUserServerList blossomUserServerList;
  late Search search;
  late Software software;
  late GiftWrap giftWrap;
  late Dms dms;
  late Connectivy connectivity;
  late DecryptedEventPayloads decryptedEventPayloads;
  late Cashu cashu;
  late Wallets wallets;
  CacheEvictionScheduler? cacheEvictionScheduler;
  late ProofOfWork proofOfWork;
  late TrustedAssertions trustedAssertions;
  final List<StreamSubscription<Set<String>>> _connectivitySubscriptions = [];

  late Nip05Usecase nip05;
  late Nip77 nip77;

  late final NetworkEngine engine;

  /// [NdkConfig] is user defined
  /// [GlobalState] global state object that schuld stay in memory
  Initialization({required NdkConfig ndkConfig, required this._globalState})
    : _ndkConfig = ndkConfig {
    // first, so what the use cases log while they are built respects it
    Logger.setLogLevel(_ndkConfig.logLevel);

    final userAgent = ndkConfig.userAgent;
    if (userAgent != null) configureDefaultUserAgent(userAgent);

    _webSocketNostrTransportFactory = WebSocketClientNostrTransportFactory(
      compressionEnabled: ndkConfig.webSocketCompression,
      pingInterval: ndkConfig.webSocketPingInterval,
      reconnectMaximumStep: ndkConfig.webSocketReconnectMaximumStep,
    );

    accounts = Accounts(_ndkConfig.eventSignerFactory);

    if (_ndkConfig.useRequestPipeline || _ndkConfig.useBroadcastPipeline) {
      // The pipelines own their connections and auth state. RelayManager is
      // not used by this path at all, not even as a transport bridge.
      final pool = PipelineRelayPool(
        transportFactory: _webSocketNostrTransportFactory,
        blockedRelays: _globalState.blockedRelays,
      );
      final auth = PipelineAuth(
        accounts: accounts,
        authHandler: _ndkConfig.authHandler,
        authCallbackTimeout: _ndkConfig.authCallbackTimeout,
        openConnection: (key, {source = ConnectionSource.explicit}) =>
            pool.connect(key, connectionSource: source),
        sendAuthEvent: pool.sendAuth,
        generationOf: pool.generationOf,
      );
      pool.attachAuth(auth);
      _pipelineRelayPool = pool;
      _pipelineAuth = auth;
    }

    switch (_ndkConfig.engine) {
      case NdkEngine.RELAY_SETS:
        relayManager = RelayManager(
          globalState: _globalState,
          accounts: accounts,
          nostrTransportFactory: _webSocketNostrTransportFactory,
          bootstrapRelays: _ndkConfig.bootstrapRelays,
          authCallbackTimeout: _ndkConfig.authCallbackTimeout,
          authHandler: _ndkConfig.authHandler,
          relayInfoRepo: RelayInfoHttpRepoImpl(httpDS: _httpRequestDS),
        );

        engine = RelaySetsEngine(
          eventStore: _ndkConfig.cache,
          userRelayListStore: _ndkConfig.cache,
          relayManager: relayManager,
          bootstrapRelays: _ndkConfig.bootstrapRelays,
        );
        break;
      case NdkEngine.JIT:
        relayManager = RelayManager<JitEngineRelayConnectivityData>(
          globalState: _globalState,
          accounts: accounts,
          nostrTransportFactory: _webSocketNostrTransportFactory,
          bootstrapRelays: _ndkConfig.bootstrapRelays,
          engineAdditionalDataFactory: JitEngineRelayConnectivityDataFactory(),
          authCallbackTimeout: _ndkConfig.authCallbackTimeout,
          authHandler: _ndkConfig.authHandler,
          relayInfoRepo: RelayInfoHttpRepoImpl(httpDS: _httpRequestDS),
        );

        engine = JitEngine(
          cache: _ndkConfig.cache,
          ignoreRelays: _ndkConfig.ignoreRelays,
          relayManagerLight: relayManager,
          globalState: _globalState,
          bootstrapRelays: _ndkConfig.bootstrapRelays,
        );
        break;
    }

    /// repositories
    final Nip05Repository nip05repository = Nip05HttpRepositoryImpl(
      httpDS: _httpRequestDS,
    );

    final BlossomRepository blossomRepository = BlossomRepositoryImpl(
      client: _httpRequestDS,
      fileIO: createFileIO(),
    );

    final CashuRepo cashuRepo = CashuRepoImpl(client: _httpRequestDS);

    ///   use cases
    cacheRead = CacheRead(_ndkConfig.cache);
    decryptedEventPayloads = DecryptedEventPayloads(
      decryptedEventPayloadStore: _ndkConfig.cache,
    );

    requests = Requests(
      defaultQueryTimeout: _ndkConfig.defaultQueryTimeout,
      globalState: _globalState,
      cacheRead: cacheRead,
      eventStore: _ndkConfig.cache,
      networkEngine: engine,
      relayManager: relayManager,
      eventVerifier: _ndkConfig.eventVerifier,
      eventOutFilters: _ndkConfig.eventOutFilters,
      debugMode: _ndkConfig.debugMode,
    );

    if (_ndkConfig.useRequestPipeline) {
      requests.pipelineRunner = PipelineRequestRunner(
        globalState: _globalState,
        pool: _pipelineRelayPool!,
        auth: _pipelineAuth!,
        eventStore: _ndkConfig.cache,
        eventVerifier: _ndkConfig.eventVerifier,
        eventOutFilters: _ndkConfig.eventOutFilters,
        verifiedEventIds: requests.verifiedEventIds,
        bootstrapRelays: _ndkConfig.bootstrapRelays,
        routingPolicy: _ndkConfig.requestRoutingPolicy,
      );
    }

    _attachGossip();

    if (_ndkConfig.useBroadcastPipeline) {
      _broadcastPipeline = BroadcastPipeline(
        pool: _pipelineRelayPool!,
        auth: _pipelineAuth!,
        routingPolicy:
            _ndkConfig.broadcastRoutingPolicy ??
            DirectBroadcastRoutingPolicy(
              defaultRelays: _ndkConfig.bootstrapRelays,
            ),
        skipCheck: (event) =>
            obsoleteBroadcastSkipReason(_ndkConfig.cache, event),
      );
    }

    final broadcastSender = BroadcastSender(
      globalState: _globalState,
      networkEngine: engine,
      eventStore: _ndkConfig.cache,
      accounts: accounts,
      considerDonePercent: _ndkConfig.defaultBroadcastConsiderDonePercent,
      timeout: _ndkConfig.defaultBroadcastTimeout,
      saveToCache: _ndkConfig.defaultBroadcastSaveToCache,
      pipeline: _broadcastPipeline,
    );
    pendingBroadcastDelivery = PendingBroadcastDelivery(
      eventStore: _ndkConfig.cache,
      eventDeliveryStore: _ndkConfig.cache,
      broadcastSender: broadcastSender,
      accounts: accounts,
      isRelayPermitted: _isRetryPermitted,
    );
    broadcast = Broadcast(
      broadcastSender: broadcastSender,
      accounts: accounts,
      eventStore: _ndkConfig.cache,
      eventDeliveryStore: _ndkConfig.cache,
      pendingDelivery: pendingBroadcastDelivery,
      retryRoutedBroadcasts: _ndkConfig.retryRoutedBroadcasts,
    );
    if (_ndkConfig.pendingDeliveryRetriesEnabled) {
      _startPendingDeliveryRetries();
    }

    // Initialize nwc and cashu before walletsOperationsRepo since they are dependencies
    nwc = Nwc(
      requests: requests,
      broadcast: broadcast,
      eventSignerFactory: _ndkConfig.eventSignerFactory,
      // The pipeline sends REQs on its own connections, never RelayManager's.
      waitForRequestSent: _ndkConfig.useRequestPipeline
          ? _pipelineRelayPool!.waitForRequestSent
          : relayManager.waitForRequestSent,
    );

    if (_ndkConfig.walletsRepo == null) {
      // auto detect if the provided cache manager has wallets capabilities.
      if (_ndkConfig.cache is WalletsRepo) {
        _ndkConfig.walletsRepo = _ndkConfig.cache as WalletsRepo;
      } else {
        _ndkConfig.walletsRepo = StubWalletsRepo();
      }
    }

    cashu = Cashu(
      cashuRepo: cashuRepo,
      walletsRepo: _ndkConfig.walletsRepo!,
      cashuStore: _ndkConfig.cache,
      cashuUserSeedphrase: _ndkConfig.cashuUserSeedphrase,
      cashuKeyDerivation: DartCashuKeyDerivation(),
      mintRecommendations: CashuMintRecommendations(
        requests: CashuRequestsAdapter(requests),
      ),
      autoVerifyMintCounters: _ndkConfig.autoVerifyMintCounters,
    );

    // Create wallet providers
    final cashuProvider = CashuWalletProvider(cashu);
    final nwcProvider = NwcWalletProvider(nwc);

    bunkers = Bunkers(
      broadcast: broadcast,
      requests: requests,
      eventSignerFactory: _ndkConfig.eventSignerFactory,
    );

    follows = Follows(
      requests: requests,
      eventStore: _ndkConfig.cache,
      contactListStore: _ndkConfig.cache,
      broadcast: broadcast,
      accounts: accounts,
    );

    metadatas = Metadatas(
      requests: requests,
      eventStore: _ndkConfig.cache,
      metadataStore: _ndkConfig.cache,
      broadcast: broadcast,
      accounts: accounts,
    );

    userRelayLists = UserRelayLists(
      requests: requests,
      eventStore: _ndkConfig.cache,
      userRelayListStore: _ndkConfig.cache,
      broadcast: broadcast,
      accounts: accounts,
    );

    lists = Lists(
      requests: requests,
      eventStore: _ndkConfig.cache,
      broadcast: broadcast,
      accounts: accounts,
      eventSignerFactory: _ndkConfig.eventSignerFactory,
      decryptedEventPayloads: decryptedEventPayloads,
    );

    relaySets = RelaySets(
      userRelayListStore: _ndkConfig.cache,
      userRelayLists: userRelayLists,
      relayManager: relayManager,
      blockedRelays: _globalState.blockedRelays,
    );

    nip05 = Nip05Usecase(
      nip05Store: _ndkConfig.cache,
      nip05Repository: nip05repository,
    );

    final LnurlTransport lnurlTransport = LnurlTransportHttpImpl(
      _httpRequestDS,
    );

    lnurl = Lnurl(transport: lnurlTransport);

    // Create LNURL wallet provider after lnurl is initialized
    final lnurlProvider = LnurlWalletProvider(lnurl);
    const bolt12Provider = Bolt12WalletProvider();
    final lnbitsProvider = LnBitsWalletProvider();

    zaps = Zaps(requests: requests, nwc: nwc, lnurl: lnurl);

    final BlossomAccounts blossomAccounts = BlossomAccountsAdapter(accounts);
    blossomUserServerList = BlossomUserServerList(
      requests: BlossomRequestsAdapter(requests),
      broadcast: BlossomBroadcastAdapter(broadcast),
      accounts: blossomAccounts,
    );

    blossom = Blossom(
      blossomRepository: blossomRepository,
      accounts: blossomAccounts,
      blossomUserServerList: blossomUserServerList,
      eventSignerFactory: _ndkConfig.eventSignerFactory,
      authHandler: _ndkConfig.authHandler,
    );

    files = Files(blossom: blossom);

    search = Search(
      eventStore: _ndkConfig.cache,
      metadataStore: _ndkConfig.cache,
      requests: requests,
    );
    software = Software(requests: requests);

    giftWrap = GiftWrap(
      accounts: accounts,
      eventVerifier: _ndkConfig.eventVerifier,
      eventSignerFactory: _ndkConfig.eventSignerFactory,
      decryptedEventPayloads: decryptedEventPayloads,
    );
    dms = Dms(
      accounts: accounts,
      requests: requests,
      broadcast: broadcast,
      giftWrap: giftWrap,
      userRelayLists: userRelayLists,
      eventStore: _ndkConfig.cache,
      eventVerifier: _ndkConfig.eventVerifier,
    );

    connectivity = Connectivy(
      relayManager,
      pipelineRelayPool: _pipelineRelayPool,
    );

    wallets = Wallets(
      providers: [
        cashuProvider,
        nwcProvider,
        lnurlProvider,
        bolt12Provider,
        lnbitsProvider,
      ],
      repository: _ndkConfig.walletsRepo!,
    );
    proofOfWork = ProofOfWork();

    nip77 = Nip77(
      globalState: _globalState,
      relayManager: relayManager,
      eventStore: _ndkConfig.cache,
    );

    // Wire up NIP-77 handlers
    relayManager.onNegMsg = nip77.processNegMsg;
    relayManager.onNegErr = nip77.processNegErr;
    relayManager.onNegClosed = nip77.processNegClosed;

    trustedAssertions = TrustedAssertions(
      requests: requests,
      defaultProviders: _ndkConfig.defaultTrustedProviders,
    );

    if (_ndkConfig.cacheEvictionEnabled) {
      cacheEvictionScheduler = CacheEvictionScheduler(
        cacheManager: _ndkConfig.cache,
        policy: _ndkConfig.cacheEvictionPolicy,
        startupDelay: _ndkConfig.cacheEvictionStartupDelay,
        interval: _ndkConfig.cacheEvictionInterval,
        runOnStartup: _ndkConfig.runCacheEvictionOnStartup,
      )..start();
    }
  }

  /// Close all active NIP-77 negotiations
  void closeAllNip77Negotiations() {
    nip77.closeAll();
  }

  Future<void> dispose() async {
    for (final MapEntry(key: context, value: services)
        in _attachedGossip.entries) {
      context.stopDiscovery(services);
    }
    _broadcastPipeline?.dispose();
    await Future.wait([
      pendingBroadcastDelivery.stop(),
      ?cacheEvictionScheduler?.stop(),
    ]);
    await Future.wait([
      for (final subscription in _connectivitySubscriptions)
        subscription.cancel(),
    ]);
    await _pipelineAuth?.dispose();
    await _pipelineRelayPool?.closeAll();
    _httpRequestDS.abortPending();
    for (final MapEntry(key: context, value: services)
        in _attachedGossip.entries) {
      context.detach(services);
    }
  }

  bool _isRelayPermitted(String relayUrl) =>
      !_globalState.blockedRelays.contains(relayUrl) &&
      !_ignoredRelays.contains(relayUrl);

  bool _isRetryPermitted(String relayUrl) =>
      _isRelayPermitted(relayUrl) &&
      switch (_ndkConfig.broadcastRoutingPolicy) {
        GossipBroadcastRoutingPolicy(:final context) => context.isAllowed(
          relayUrl,
        ),
        _ => true,
      };

  void _attachGossip() {
    final contexts = {
      if (_ndkConfig.requestRoutingPolicy case GossipRequestRoutingPolicy(
        :final AttachableGossipContext context,
      ))
        context,
      if (_ndkConfig.broadcastRoutingPolicy case GossipBroadcastRoutingPolicy(
        :final AttachableGossipContext context,
      ))
        context,
    };
    for (final context in contexts) {
      final services = GossipServices(
        relayLists: EventStoreRelayLists(_ndkConfig.cache),
        relayListQuery: RequestsRelayListQuery(requests),
        knownEvents: EventStoreKnownEvents(_ndkConfig.cache),
        relaySets: _ndkConfig.cache,
        fallbackRelays: _ndkConfig.bootstrapRelays,
        isAllowed: _isRelayPermitted,
        relayHealth: () => _pipelineRelayPool?.relayHealth ?? const {},
      );
      context.attach(services);
      _attachedGossip[context] = services;
    }
  }

  /// A relay is reachable when either transport stack is connected to it: the
  /// pool carries pipeline broadcasts, while [relayManager] keeps dialing the
  /// bootstrap relays and may carry the requests of a remote signer.
  void _startPendingDeliveryRetries() {
    final pool = _broadcastPipeline == null ? null : _pipelineRelayPool;
    _connectivitySubscriptions.addAll([
      _retryOnceReachable(
        relayManager.relayConnectivityChanges.map(_openRelayUrls),
      ),
      if (pool != null) _retryOnceReachable(pool.connectedRelayUrlChanges),
    ]);
    pendingBroadcastDelivery.startPeriodicRetry(
      connectedRelayUrls: () => {
        for (final relay in relayManager.connectedRelays) relay.url,
        ...?pool?.connectedRelayUrls,
      },
      reconnectRelay: (relayUrl) =>
          pool?.connect(
            RelayConnectionKey.anonymous(relayUrl),
            failFast: true,
          ) ??
          relayManager.reconnectRelay(
            relayUrl,
            connectionSource: ConnectionSource.explicit,
            force: true,
          ),
      retryInterval: _ndkConfig.pendingDeliveryRetryInterval,
    );
  }

  static Set<String> _openRelayUrls(List<RelayConnectivity> connections) => {
    for (final connection in connections)
      if (connection.relayTransport?.isOpen() ?? false) connection.url,
  };

  /// Deliveries are addressed by relay, so a relay counts as reachable as soon
  /// as one of its connections is open.
  StreamSubscription<Set<String>> _retryOnceReachable(
    Stream<Set<String>> connectedRelayUrls,
  ) {
    var known = <String>{};
    return connectedRelayUrls.listen((connected) {
      final reachable = connected.difference(known);
      known = connected;
      for (final relayUrl in reachable) {
        unawaited(
          pendingBroadcastDelivery.retryInteractiveSigningForTransportRelay(
            relayUrl,
          ),
        );
        unawaited(pendingBroadcastDelivery.flushForRelay(relayUrl));
      }
    });
  }
}
