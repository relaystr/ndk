// The gossip API is experimental, and may still change.
// ignore_for_file: avoid_print, experimental_member_use
import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_demo/l10n/app_localizations_context.dart';
import 'package:ndk_demo/router.dart';
import 'package:ndk_drift/ndk_drift.dart';
import 'package:ndk_flutter/l10n/app_localizations.dart' as ndk_flutter;
import 'package:ndk_flutter/ndk_flutter.dart';

import 'dm_live_state.dart';
import 'l10n/generated/sample_app_localizations.dart';
import 'network/network_settings.dart';
import 'protocol_registration.dart';

bool signerAppAvailable = false;

late Ndk ndk;
late NdkFlutter ndkFlutter;

/// what [ndk] was created with
late NetworkSettings networkSettings;
late NetworkSettingsStore networkSettingsStore;

/// how [ndk] routes on the pipelines, null while it uses the engine
Gossip? gossip;
late NAppUpdateController appUpdater;
Future<void> Function(String url)? activeWalletProtocolHandler;
final localeNotifier = ValueNotifier<Locale>(const Locale('en'));
final appLinks = AppLinks();
DmLiveState? _dmLiveState;
DmLiveState get dmLiveState => _dmLiveState ??= DmLiveState(ndk: ndk)..start();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  try {
    await registerProtocol('ndk');
  } catch (error) {
    print('MyApp: Error registering protocol: $error');
  }

  try {
    const signer = Nip55Signer();
    signerAppAvailable = await signer.isAppInstalled();
  } catch (e) {
    // not on android or no signer app installed
  }

  final cacheManager = await DriftCacheManager.create();

  // The default data protection keychain needs an entitlement ad-hoc signing can't grant.
  const secureStorage = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );

  // Load the cashu seed phrase from secure storage, generating a fresh one on
  // first run. Never hardcode this — it controls cashu funds.
  final cashuSeedPhrase = await const CashuSeedStore(storage: secureStorage)
      .loadOrCreate();

  networkSettingsStore = const NetworkSettingsStore(secureStorage);
  networkSettings = await networkSettingsStore.load();
  final routing = gossip = networkSettings.createGossip();

  final eventVerifier = kIsWeb ? WebEventVerifier() : RustEventVerifier();
  ndk = Ndk(
    NdkConfig(
      useRequestPipeline: routing != null,
      useBroadcastPipeline: routing != null,
      requestRoutingPolicy: routing?.requestRouting,
      broadcastRoutingPolicy: routing?.broadcastRouting,
      retryRoutedBroadcasts: routing != null,
      eventVerifier: eventVerifier,
      cache: cacheManager,
      walletsRepo: FlutterSecureStorageWalletsRepo(storage: secureStorage),
      logLevel: Logger.logLevels.info,
      cashuUserSeedphrase: CashuUserSeedphrase(seedPhrase: cashuSeedPhrase),
    ),
  );
  ndkFlutter = NdkFlutter(ndk: ndk, storage: secureStorage);
  appUpdater = NAppUpdateController.self(
    ndkFlutter: ndkFlutter,
    app: const SoftwareAppRef(
      publisher:
          '30782a8323b7c98b172c5a2af7206bb8283c655be6ddce11133611a03d5f1177',
      identifier: 'relaystr.ndk.sample',
    ),
    currentVersion: packageVersion,
    externalUpdateUrl: Uri.parse('https://github.com/relaystr/ndk/'),
    channel: 'main',
    relays: const ['wss://relay.zapstore.dev'],
  );
  unawaited(appUpdater.start());
  final _ = dmLiveState;

  await ndkFlutter.restoreAccountsState();

  GoRouter.optionURLReflectsImperativeAPIs = true;

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _linkSubscription = appLinks.uriLinkStream.listen(
      (uri) => onProtocolUrlReceived(uri.toString()),
      onError: (Object error) => print('MyApp: Error receiving URL: $error'),
    );
  }

  void onProtocolUrlReceived(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.scheme == 'ndk' && uri.host == 'nwc') {
        final handler = activeWalletProtocolHandler;
        if (handler != null) {
          handler(url);
        } else {
          appRouter.go('/wallets', extra: url);
        }
      }
    } catch (e) {
      print('MyApp: Error parsing protocol URL: $e');
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    appUpdater.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: localeNotifier,
      builder: (context, locale, _) => MaterialApp.router(
        onGenerateTitle: (context) => context.l10n.appName,
        locale: locale,
        localizationsDelegates: const [
          SampleAppLocalizations.delegate,
          ndk_flutter.AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        // Use ndk_flutter's locale list — it's the superset that includes the
        // extra locales (fi, pt, pt_BR) translated in that package. The sample
        // app shell falls back to English for those via the delegate above.
        supportedLocales: ndk_flutter.AppLocalizations.supportedLocales,
        routerConfig: appRouter,
        builder: (context, child) => Stack(
          children: [
            SafeArea(top: false, child: child ?? const SizedBox.shrink()),
            NPendingRequests(ndkFlutter: ndkFlutter),
          ],
        ),
      ),
    );
  }
}
