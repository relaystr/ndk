import 'dart:io';

import 'package:ndk/ndk.dart';

/// Whether this test run sends requests and broadcasts through the pipelines
/// instead of the engines, chosen with `NDK_TEST_PIPELINE=1`.
final bool _runsOnPipelines = Platform.environment['NDK_TEST_PIPELINE'] == '1';

/// Builds the [Ndk] of a test, without [config] like [Ndk.defaultConfig].
///
/// On a pipeline run it turns both pipelines on, routed by a [Gossip] that does
/// what the engines do on their own. Tests that choose a pipeline or a routing
/// policy themselves call [Ndk.new] instead.
Ndk createTestNdk([NdkConfig? config]) {
  final chosen =
      config ??
      NdkConfig(cache: MemCacheManager(), eventVerifier: Bip340EventVerifier());
  if (_runsOnPipelines) {
    final gossip = Gossip(
      discoveryRelays: chosen.bootstrapRelays,
      allowLocalRelays: true,
    );
    chosen
      ..useRequestPipeline = true
      ..useBroadcastPipeline = true
      ..requestRoutingPolicy = gossip.requestRouting
      ..broadcastRoutingPolicy = gossip.broadcastRouting;
  }
  return Ndk(chosen);
}

/// Like [Ndk.emptyBootstrapRelaysConfig], on the path of this test run.
Ndk createTestNdkWithoutBootstrapRelays() => createTestNdk(
  NdkConfig(
    cache: MemCacheManager(),
    eventVerifier: Bip340EventVerifier(),
    bootstrapRelays: [],
  ),
);
