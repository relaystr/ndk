import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:ndk_demo/l10n/app_localizations_context.dart';

import 'accounts_page.dart';
import 'blossom_page.dart';
import 'follows_page.dart';
import 'gossip/gossip_demo.dart';
import 'gossip/gossip_page.dart';
import 'home_page.dart';
import 'main.dart';
import 'dm_page.dart';
import 'network/network_page.dart';
import 'nip49_page.dart';
import 'nip77_page.dart';
import 'profile_page.dart';
import 'quantum_secure_page.dart';
import 'relays_page.dart';
import 'verification_timeout_page.dart';
import 'wallets.dart';
import 'widgets_demo_page.dart';

final appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(path: '/', redirect: (_, __) => '/home'),
    GoRoute(path: '/home', builder: (context, state) => const HomePage()),
    GoRoute(
      path: '/accounts',
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.tabAccounts)),
        body: const AccountsPage(),
      ),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.tabProfile)),
        body: ProfilePage(
          ndkFlutter: ndkFlutter,
          getLoggedPubkey: () => ndk.accounts.getPublicKey(),
          initialPubkey:
              state.extra as String? ?? state.uri.queryParameters['pubkey'],
        ),
      ),
    ),
    GoRoute(
      path: '/relays',
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.tabRelays)),
        body: const RelaysPage(),
      ),
    ),
    GoRoute(
      path: '/blossom',
      builder: (context, state) => BlossomMediaPage(ndk: ndk),
    ),
    GoRoute(
      path: '/wallets',
      builder: (context, state) =>
          WalletsPage(initialUrl: state.extra as String?),
    ),
    GoRoute(
      path: '/widgets',
      builder: (context, state) => const WidgetsDemoPage(),
    ),
    GoRoute(path: '/dm', builder: (context, state) => const DmInboxPage()),
    GoRoute(
      path: '/dm/conversation/:pubkey',
      builder: (context, state) =>
          DmConversationPage(peerPubKey: state.pathParameters['pubkey']!),
    ),
    GoRoute(
      path: '/dm/compose',
      builder: (context, state) => DmComposePage(
        initialRecipientPubKey:
            state.extra as String? ?? state.uri.queryParameters['recipient'],
      ),
    ),
    GoRoute(path: '/follows', builder: (context, state) => const FollowsPage()),
    GoRoute(
      path: '/gossip',
      builder: (context, state) => GossipPage(
        ndkFlutter: ndkFlutter,
        createDemo: switch (gossip) {
          final gossip? => () => GossipDemo(
            ndk: ndk,
            gossip: gossip,
            useSuggestedRelays: networkSettings.useSuggestedRelays,
          ),
          null => null,
        },
        onSettings: () => context.push('/network'),
      ),
    ),
    GoRoute(
      path: '/network',
      builder: (context, state) =>
          NetworkPage(active: networkSettings, store: networkSettingsStore),
    ),
    GoRoute(
      path: '/quantum',
      builder: (context, state) => const QuantumSecurePage(),
    ),
    GoRoute(path: '/nip49', builder: (context, state) => const Nip49Page()),
    GoRoute(path: '/nip77', builder: (context, state) => const Nip77Page()),
    GoRoute(
      path: '/verification-timeout',
      builder: (context, state) => const VerificationTimeoutPage(),
    ),
  ],
);
