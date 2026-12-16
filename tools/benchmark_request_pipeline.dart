// Reproducible benchmark for the ndk_core request pipeline.
//
// It runs the real collector + routing policy + coordinator + connection pool
// against deterministic in-process transports, so results are comparable
// across runs and machines without network or real relays.
//
// Usage:
//   dart run tools/benchmark_request_pipeline.dart [options]
//
// Options:
//   --iterations=N   measured iterations per scenario (default 50)
//   --warmup=N       discarded warmup iterations (default 10)
//   --timeout=MS     query timeout used by the scenarios (default 500)
//   --slow-connect=MS simulated slow-relay connect delay (default 1500)
//   --json=PATH      also write the JSON report to PATH
//   --bmf=PATH       write Bencher Metric Format JSON to PATH
//   --assert         exit non-zero when a scenario regresses
//   --help           print this help
//
// The report is printed as JSON to stdout (after a marker line) and, when
// --json is given, written to that file. Compare two runs by diffing reports.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:ndk_core/ndk_core.dart';

const _jsonMarker = '=== BENCHMARK JSON ===';

/// Deterministic in-process relay transport.
class _FakeRelay implements NostrTransport {
  _FakeRelay({Duration connectDelay = Duration.zero, this.onReq}) {
    if (connectDelay <= Duration.zero) {
      _opened.complete();
    } else {
      Future<void>.delayed(connectDelay, () {
        if (!_opened.isCompleted) _opened.complete();
      });
    }
  }

  final Completer<void> _opened = Completer<void>();
  final StreamController<dynamic> _incoming =
      StreamController<dynamic>.broadcast();
  final void Function(_FakeRelay relay, List<dynamic> message)? onReq;

  final List<List<dynamic>> received = [];
  DateTime? firstReqAt;

  @override
  late Future<void> ready = _opened.future;

  @override
  bool isOpen() => _opened.isCompleted;

  @override
  bool isConnecting() => false;

  @override
  Future<void> close() async {
    if (!_opened.isCompleted) _opened.complete();
    if (!_incoming.isClosed) await _incoming.close();
  }

  @override
  StreamSubscription listen(
    void Function(dynamic) onData, {
    Function? onError,
    void Function()? onDone,
  }) =>
      _incoming.stream.listen(onData, onError: onError, onDone: onDone);

  @override
  void send(dynamic data) {
    final message = jsonDecode(data as String) as List<dynamic>;
    received.add(message);
    if (message[0] == 'REQ') {
      firstReqAt ??= DateTime.now();
      onReq?.call(this, message);
    }
  }

  @override
  int? closeCode() => null;

  @override
  String? closeReason() => null;

  void emit(String frame) {
    if (!_incoming.isClosed) _incoming.add(frame);
  }
}

class _FakeRelayFactory implements NostrTransportFactory {
  _FakeRelayFactory(this.builders) {
    _reset();
  }

  final Map<String, _FakeRelay Function()> builders;
  final Map<String, List<_FakeRelay>> _created = {};

  void _reset() {
    for (final url in builders.keys) {
      _created[url] = <_FakeRelay>[];
    }
  }

  @override
  NostrTransport call(
    String url, {
    Function? onReconnect,
    Function(int?, Object?, String?)? onDisconnect,
  }) {
    final relay = builders[url]!();
    _created.putIfAbsent(url, () => <_FakeRelay>[]).add(relay);
    return relay;
  }

  _FakeRelay? probe(String url) {
    final list = _created[url];
    return list == null || list.isEmpty ? null : list.first;
  }
}

class _Scenario {
  final String name;
  final List<String> relays;
  final Duration timeout;
  final String? dispatchProbeRelay;

  const _Scenario({
    required this.name,
    required this.relays,
    required this.timeout,
    this.dispatchProbeRelay,
  });
}

class _Run {
  final double terminalMs;
  final double? dispatchMs;
  final int delivered;
  final int sources;
  final String terminalKind;

  const _Run({
    required this.terminalMs,
    required this.dispatchMs,
    required this.delivered,
    required this.sources,
    required this.terminalKind,
  });
}

class _Stats {
  final List<double> values;

  _Stats(this.values);

  double get min => values.reduce(math.min);
  double get max => values.reduce(math.max);
  double get mean => values.reduce((a, b) => a + b) / values.length;

  double _percentile(double p) {
    final sorted = [...values]..sort();
    final index = ((sorted.length - 1) * p).round();
    return sorted[index];
  }

  double get p50 => _percentile(0.50);
  double get p90 => _percentile(0.90);
  double get p99 => _percentile(0.99);

  Map<String, double> toJson() => {
        'min': min,
        'p50': p50,
        'p90': p90,
        'p99': p99,
        'max': max,
        'mean': mean,
      };
}

String _eose(String wireId) => jsonEncode(['EOSE', wireId]);

Nip01Event _benchEvent() => Nip01Event(
      pubKey: 'a' * 64,
      kind: 1,
      tags: const [],
      content: 'benchmark',
    );

void _replyWithEvents(_FakeRelay relay, List<dynamic> message) {
  if (message[0] != 'REQ') return;
  for (final event in _benchEventList) {
    relay.emit(
      jsonEncode([
        'EVENT',
        message[1],
        Nip01EventModel.fromEntity(event).toJson(),
      ]),
    );
  }
  relay.emit(_eose(message[1] as String));
}

final List<Nip01Event> _benchEventList = [_benchEvent()];

_FakeRelay _healthyRelay() => _FakeRelay(
    onReq: (relay, message) => relay.emit(_eose(message[1] as String)));

_FakeRelay _closedRelay() => _FakeRelay(
      onReq: (relay, message) => relay.emit(
        jsonEncode(['CLOSED', message[1], 'blocked: not allowed']),
      ),
    );

_FakeRelay _noticeRelay() => _FakeRelay(
      onReq: (relay, message) {
        relay.emit(jsonEncode(['NOTICE', 'welcome']));
        relay.emit(_eose(message[1] as String));
      },
    );

_FakeRelay _eventRelay() => _FakeRelay(onReq: _replyWithEvents);

List<_Scenario> _scenarios(Duration timeout) => [
      _Scenario(
        name: 'single_healthy_relay',
        relays: const ['wss://bench/a'],
        timeout: timeout,
      ),
      _Scenario(
        name: 'fast_relay_behind_slow_connect',
        relays: const ['wss://bench/slow', 'wss://bench/fast'],
        timeout: const Duration(seconds: 5),
        dispatchProbeRelay: 'wss://bench/fast',
      ),
      _Scenario(
        name: 'one_relay_closed_one_healthy',
        relays: const ['wss://bench/closed', 'wss://bench/healthy'],
        timeout: timeout,
      ),
      _Scenario(
        name: 'relay_sends_notice',
        relays: const ['wss://bench/notice'],
        timeout: timeout,
      ),
      _Scenario(
        name: 'same_event_from_two_relays',
        relays: const ['wss://bench/r1', 'wss://bench/r2'],
        timeout: timeout,
      ),
    ];

Map<String, _FakeRelay Function()> _buildersFor(
  _Scenario scenario,
  Duration slowConnect,
) {
  final builders = <String, _FakeRelay Function()>{};
  for (final url in scenario.relays) {
    if (url.endsWith('/slow')) {
      builders[url] = () => _FakeRelay(
            connectDelay: slowConnect,
            onReq: (relay, message) => relay.emit(_eose(message[1] as String)),
          );
    } else if (url.endsWith('/fast')) {
      builders[url] = _healthyRelay;
    } else if (url.endsWith('/closed')) {
      builders[url] = _closedRelay;
    } else if (url.endsWith('/notice')) {
      builders[url] = _noticeRelay;
    } else if (url.endsWith('/r1') || url.endsWith('/r2')) {
      builders[url] = _eventRelay;
    } else {
      builders[url] = _healthyRelay;
    }
  }
  return builders;
}

Future<_Run> _runOnce(
  _Scenario scenario,
  int iteration,
  Duration slowConnect,
) async {
  final factory = _FakeRelayFactory(_buildersFor(scenario, slowConnect));
  final pool = PipelineRelayPool(transportFactory: factory);
  final auth = PipelineAuth(
    openConnection: (key, {source = ConnectionSource.explicit}) =>
        pool.connect(key, connectionSource: source),
    sendAuthEvent: pool.sendAuth,
    generationOf: pool.generationOf,
  );
  pool.attachAuth(auth);
  final pipeline = RequestPipeline(
    routingPolicy: SimpleRoutingPolicy(defaultRelays: const []),
    coordinatorFactory: (sinks, request) => PipelineCoordinator(
      pool: pool,
      auth: auth,
      sinks: sinks,
    ),
    reEmitOnAdditionalSource: true,
  );
  final descriptor = RequestDescriptor(
    requestId: 'bench-$iteration',
    name: null,
    kind: RequestKind.query,
    filters: [
      Filter(kinds: const [1])
    ],
    explicitRelays: scenario.relays,
    hintedRelays: null,
    cacheRead: false,
    cacheWrite: false,
    closeOnEOSE: true,
    timeoutDuration: scenario.timeout,
    desiredCoverage: 1,
    auth: null,
  );

  final delivered = <DeliverableEvent>[];
  final start = DateTime.now();
  final handle = pipeline.start(descriptor);
  final subscription = handle.stream.listen(delivered.add);
  final terminal = await handle.terminals.first.timeout(
    const Duration(seconds: 30),
  );
  final end = DateTime.now();
  await subscription.cancel();
  await pool.closeAll();
  await auth.dispose();

  final probeUrl = scenario.dispatchProbeRelay;
  final probe = probeUrl == null ? null : factory.probe(probeUrl);
  final dispatchMs = probe?.firstReqAt == null
      ? null
      : probe!.firstReqAt!.difference(start).inMicroseconds / 1000.0;

  return _Run(
    terminalMs: end.difference(start).inMicroseconds / 1000.0,
    dispatchMs: dispatchMs,
    delivered: delivered.length,
    sources: delivered.map((d) => d.provenance.source).toSet().length,
    terminalKind: terminal.kind.name,
  );
}

Future<Map<String, dynamic>> _measure(
  _Scenario scenario, {
  required int iterations,
  required int warmup,
  required Duration slowConnect,
}) async {
  final runs = <_Run>[];
  for (var i = 0; i < iterations + warmup; i++) {
    final run = await _runOnce(scenario, i, slowConnect);
    if (i >= warmup) runs.add(run);
  }

  final terminals = _Stats(runs.map((r) => r.terminalMs).toList());
  final dispatches = runs.map((r) => r.dispatchMs).whereType<double>().toList();

  final kinds = <String, int>{};
  for (final run in runs) {
    kinds.update(run.terminalKind, (v) => v + 1, ifAbsent: () => 1);
  }

  return {
    'scenario': scenario.name,
    'iterations': iterations,
    'terminal_ms': terminals.toJson(),
    if (dispatches.isNotEmpty) 'dispatch_ms': _Stats(dispatches).toJson(),
    'deliveries': runs.isEmpty ? 0 : runs.first.delivered,
    'distinct_sources': runs.isEmpty ? 0 : runs.first.sources,
    'terminal_kinds': kinds,
  };
}

Map<String, Object> _toBmf(Map<String, dynamic> report) {
  final benchmarks = <String, List<Map<String, Object>>>{};
  for (final raw in report['scenarios'] as List) {
    final scenario = raw as Map<String, dynamic>;
    final measures = <String, Map<String, double>>{
      'latency': _latencyNs(scenario['terminal_ms'] as Map<String, dynamic>),
      'deliveries': {'value': (scenario['deliveries'] as num).toDouble()},
      'distinct-sources': {
        'value': (scenario['distinct_sources'] as num).toDouble(),
      },
    };
    final dispatch = scenario['dispatch_ms'] as Map<String, dynamic>?;
    if (dispatch != null) {
      measures['dispatch-latency'] = _latencyNs(dispatch);
    }
    benchmarks[scenario['scenario'] as String] = [
      {'measures': measures},
    ];
  }
  return benchmarks;
}

Map<String, double> _latencyNs(Map<String, dynamic> stats) => {
      for (final entry in stats.entries)
        _metricName(entry.key): (entry.value as num).toDouble() * 1000000,
    };

String _metricName(String key) => key == 'p50' ? 'median' : key;

Map<String, dynamic> _parseArgs(List<String> args) {
  final parsed = <String, dynamic>{
    'iterations': 50,
    'warmup': 10,
    'timeout': 500,
    'slowConnect': 1500,
    'assert': false,
  };
  for (final arg in args) {
    if (arg == '--help' || arg == '-h') {
      parsed['help'] = true;
    } else if (arg == '--assert') {
      parsed['assert'] = true;
    } else if (arg.startsWith('--iterations=')) {
      parsed['iterations'] = int.parse(arg.split('=').last);
    } else if (arg.startsWith('--warmup=')) {
      parsed['warmup'] = int.parse(arg.split('=').last);
    } else if (arg.startsWith('--timeout=')) {
      parsed['timeout'] = int.parse(arg.split('=').last);
    } else if (arg.startsWith('--slow-connect=')) {
      parsed['slowConnect'] = int.parse(arg.split('=').last);
    } else if (arg.startsWith('--json=')) {
      parsed['json'] = arg.split('=').last;
    } else if (arg.startsWith('--bmf=')) {
      parsed['bmf'] = arg.split('=').last;
    } else {
      stderr.writeln('Unknown option: $arg');
      parsed['help'] = true;
    }
  }
  return parsed;
}

void _printHelp() {
  stdout.writeln('Reproducible ndk_core request pipeline benchmark.');
  stdout.writeln('');
  stdout.writeln(
    'Usage: dart run tools/benchmark_request_pipeline.dart [options]',
  );
  stdout.writeln(
      '  --iterations=N   measured iterations per scenario (default 50)');
  stdout.writeln('  --warmup=N       discarded warmup iterations (default 10)');
  stdout.writeln(
      '  --timeout=MS     query timeout for the scenarios (default 500)');
  stdout.writeln(
      '  --slow-connect=MS simulated slow-relay connect (default 1500)');
  stdout.writeln('  --json=PATH      also write the JSON report to PATH');
  stdout.writeln('  --bmf=PATH       write Bencher Metric Format JSON to PATH');
  stdout.writeln('  --assert         exit non-zero when a scenario regresses');
  stdout.writeln('  --help           print this help');
}

List<String> _regressions(Map<String, dynamic> report) {
  final failures = <String>[];
  final timeoutMs = report['timeout_ms'] as int;
  final slowConnectMs = report['slow_connect_ms'] as int;
  for (final raw in report['scenarios'] as List) {
    final scenario = raw as Map<String, dynamic>;
    final name = scenario['scenario'] as String;
    final kinds = (scenario['terminal_kinds'] as Map).keys.toList();
    if (kinds.length != 1 || kinds.single != 'completed') {
      failures.add('$name did not complete (kinds: ${kinds.join(',')})');
    }
    final terminal = scenario['terminal_ms'] as Map<String, dynamic>;
    if (name == 'one_relay_closed_one_healthy' ||
        name == 'relay_sends_notice') {
      if ((terminal['p99'] as double) > timeoutMs / 2) {
        failures.add('$name p99 is close to the query timeout');
      }
    }
    if (name == 'fast_relay_behind_slow_connect') {
      final dispatch = scenario['dispatch_ms'] as Map<String, dynamic>?;
      if (dispatch == null || (dispatch['p50'] as double) > slowConnectMs / 2) {
        failures.add('$name did not contact the fast relay concurrently');
      }
    }
    if (name == 'same_event_from_two_relays') {
      if (scenario['distinct_sources'] != 2) {
        failures.add('$name lost relay provenance');
      }
    }
  }
  return failures;
}

Future<void> main(List<String> args) async {
  final options = _parseArgs(args);
  if (options['help'] == true) {
    _printHelp();
    return;
  }

  final iterations = options['iterations'] as int;
  final warmup = options['warmup'] as int;
  final timeout = Duration(milliseconds: options['timeout'] as int);
  final slowConnect = Duration(milliseconds: options['slowConnect'] as int);

  final report = <String, dynamic>{
    'generated_at': DateTime.now().toUtc().toIso8601String(),
    'dart': Platform.version,
    'os': Platform.operatingSystem,
    'iterations': iterations,
    'warmup': warmup,
    'timeout_ms': timeout.inMilliseconds,
    'slow_connect_ms': slowConnect.inMilliseconds,
    'scenarios': <Map<String, dynamic>>[],
  };

  for (final scenario in _scenarios(timeout)) {
    stdout.writeln('Running ${scenario.name}...');
    final result = await _measure(
      scenario,
      iterations: iterations,
      warmup: warmup,
      slowConnect: slowConnect,
    );
    (report['scenarios'] as List).add(result);
    final terminal = result['terminal_ms'] as Map<String, dynamic>;
    stdout.writeln(
      '  ${scenario.name}: '
      'p50=${terminal['p50']!.toStringAsFixed(2)}ms '
      'p90=${terminal['p90']!.toStringAsFixed(2)}ms '
      'p99=${terminal['p99']!.toStringAsFixed(2)}ms '
      'kind=${(result['terminal_kinds'] as Map).keys.join(',')}',
    );
  }

  final encoded = const JsonEncoder.withIndent('  ').convert(report);
  stdout.writeln(_jsonMarker);
  stdout.writeln(encoded);

  final jsonPath = options['json'] as String?;
  if (jsonPath != null) {
    final file = File(jsonPath);
    await file.parent.create(recursive: true);
    await file.writeAsString('$encoded\n');
    stderr.writeln('Wrote $jsonPath');
  }

  final bmfPath = options['bmf'] as String?;
  if (bmfPath != null) {
    final bmf = const JsonEncoder.withIndent('  ').convert(_toBmf(report));
    final file = File(bmfPath);
    await file.parent.create(recursive: true);
    await file.writeAsString('$bmf\n');
    stderr.writeln('Wrote $bmfPath');
  }

  if (options['assert'] == true) {
    final failures = _regressions(report);
    if (failures.isEmpty) {
      stdout.writeln('ASSERT: PASS');
    } else {
      for (final failure in failures) {
        stderr.writeln('ASSERT: FAIL: $failure');
      }
      exitCode = 1;
    }
  }
}
