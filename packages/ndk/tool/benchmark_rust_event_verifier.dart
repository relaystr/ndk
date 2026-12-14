import 'dart:convert';

import 'package:ndk/ndk.dart';
import 'package:ndk_core/shared/nips/nip01/bip340.dart';

const _warmupIterations = 1000;
const _sampleIterations = 5000;
const _sampleCount = 9;

Future<void> main() async {
  final keyPair = Bip340.generatePrivateKey();
  final createdAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  const content = 'RustEventVerifier benchmark event';
  final id = Nip01Utils.calculateEventIdSync(
    pubKey: keyPair.publicKey,
    createdAt: createdAt,
    kind: 1,
    tags: const [],
    content: content,
  );
  final event = Nip01Event(
    id: id,
    pubKey: keyPair.publicKey,
    createdAt: createdAt,
    kind: 1,
    tags: const [],
    content: content,
    sig: Bip340.sign(id, keyPair.privateKey!),
  );
  final verifier = RustEventVerifier();

  final results = <String, List<Map<String, Object>>>{};

  void add(String name, Map<String, double> latency) {
    (results[name] ??= []).add({
      'measures': {'latency': latency},
    });
  }

  add(
    'RustEventVerifier.verify',
    await _benchmark(verifier, event, name: 'RustEventVerifier.verify'),
  );

  // Build and sign the larger fixture outside the timed verification loops.
  final largeTags = List.generate(
    200,
    (index) => ['x', '$index-${'a' * 1024}'],
  );
  final largeContent = 'b' * (64 * 1024);
  final largeId = Nip01Utils.calculateEventIdSync(
    pubKey: keyPair.publicKey,
    createdAt: createdAt,
    kind: 1,
    tags: largeTags,
    content: largeContent,
  );
  final largeEvent = Nip01Event(
    id: largeId,
    pubKey: keyPair.publicKey,
    createdAt: createdAt,
    kind: 1,
    tags: largeTags,
    content: largeContent,
    sig: Bip340.sign(largeId, keyPair.privateKey!),
  );
  add(
    'RustEventVerifier.verify.large_event',
    await _benchmark(
      verifier,
      largeEvent,
      name: 'RustEventVerifier.verify.large_event',
      warmupIterations: 100,
      sampleIterations: 500,
    ),
  );

  // ignore: avoid_print
  print(jsonEncode(results));
}

Future<Map<String, double>> _benchmark(
  RustEventVerifier verifier,
  Nip01Event event, {
  required String name,
  int warmupIterations = _warmupIterations,
  int sampleIterations = _sampleIterations,
}) async {
  for (var iteration = 0; iteration < warmupIterations; iteration++) {
    if (!await verifier.verify(event)) {
      throw StateError('$name warmup verification failed.');
    }
  }

  final samples = <double>[];
  for (var sample = 0; sample < _sampleCount; sample++) {
    final stopwatch = Stopwatch()..start();
    for (var iteration = 0; iteration < sampleIterations; iteration++) {
      if (!await verifier.verify(event)) {
        throw StateError('$name verification failed.');
      }
    }
    stopwatch.stop();
    samples.add(stopwatch.elapsedMicroseconds * 1000 / sampleIterations);
  }

  samples.sort();
  return {
    'min': samples.first,
    'median': samples[samples.length ~/ 2],
    'mean': samples.reduce((a, b) => a + b) / samples.length,
    'max': samples.last,
  };
}
