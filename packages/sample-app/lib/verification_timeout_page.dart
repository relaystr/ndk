import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

/// Wraps a verifier and counts the calls made before and after a request
/// timed out, to see whether verification keeps running for nobody.
class _CountingVerifier implements EventVerifier {
  final EventVerifier inner;
  final Stopwatch clock = Stopwatch();

  int started = 0;
  int finished = 0;
  int startedAfterTimeout = 0;
  int finishedAfterTimeout = 0;
  Duration? timedOutAt;
  Duration? lastStartedAt;
  Duration? lastFinishedAt;

  _CountingVerifier(this.inner);

  bool get _timedOut => timedOutAt != null;

  @override
  Future<bool> verify(Nip01Event event) async {
    started++;
    if (_timedOut) startedAfterTimeout++;
    lastStartedAt = clock.elapsed;
    try {
      return await inner.verify(event);
    } finally {
      finished++;
      if (_timedOut) finishedAfterTimeout++;
      lastFinishedAt = clock.elapsed;
    }
  }
}

enum _VerifierChoice {
  bip340Isolate('BIP340 (isolate on native)'),
  bip340MainThread('BIP340 (main thread)'),
  rust('Rust (native only)'),
  web('Web JS (web only)');

  final String label;
  const _VerifierChoice(this.label);

  bool get available => switch (this) {
        _VerifierChoice.rust => !kIsWeb,
        _VerifierChoice.web => kIsWeb,
        _ => true,
      };

  EventVerifier create() => switch (this) {
        _VerifierChoice.bip340Isolate => Bip340EventVerifier(),
        _VerifierChoice.bip340MainThread =>
          Bip340EventVerifier(useIsolate: false),
        _VerifierChoice.rust => RustEventVerifier(),
        _VerifierChoice.web => WebEventVerifier(),
      };
}

/// Runs a query whose timeout fires before verification can keep up, then
/// shows how many events were still verified after the timeout.
///
/// See https://github.com/relaystr/ndk/issues/391
class VerificationTimeoutPage extends StatefulWidget {
  const VerificationTimeoutPage({super.key});

  @override
  State<VerificationTimeoutPage> createState() =>
      _VerificationTimeoutPageState();
}

class _VerificationTimeoutPageState extends State<VerificationTimeoutPage> {
  final _relayController = TextEditingController(text: 'wss://nos.lol');
  final _limitController = TextEditingController(text: '2000');
  final _timeoutController = TextEditingController(text: '1500');
  _VerifierChoice _choice = _VerifierChoice.bip340MainThread;

  Ndk? _ndk;
  _CountingVerifier? _verifier;
  Timer? _refresh;
  bool _running = false;
  int _returned = 0;
  int _timeoutMs = 0;
  Duration? _queryEndedAt;
  String? _error;

  @override
  void dispose() {
    _refresh?.cancel();
    _ndk?.destroy();
    _relayController.dispose();
    _limitController.dispose();
    _timeoutController.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final limit = int.tryParse(_limitController.text) ?? 2000;
    final timeoutMs = int.tryParse(_timeoutController.text) ?? 1500;
    _timeoutMs = timeoutMs;
    final relay = _relayController.text.trim();

    // the previous run keeps its leftovers on its own instance
    await _ndk?.destroy();

    final verifier = _CountingVerifier(_choice.create());
    final ndk = Ndk(
      NdkConfig(
        eventVerifier: verifier,
        cache: MemCacheManager(),
        bootstrapRelays: [relay],
      ),
    );

    setState(() {
      _ndk = ndk;
      _verifier = verifier;
      _running = true;
      _returned = 0;
      _queryEndedAt = null;
      _error = null;
    });

    _refresh?.cancel();
    _refresh = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (mounted) setState(() {});
    });

    try {
      await ndk.relays.seedRelaysConnected;
      verifier.clock.start();
      final response = ndk.requests.query(
        filter: Filter(kinds: [Nip01Event.kTextNodeKind], limit: limit),
        cacheRead: false,
        cacheWrite: false,
        timeout: Duration(milliseconds: timeoutMs),
        timeoutCallbackUserFacing: () =>
            verifier.timedOutAt = verifier.clock.elapsed,
      );
      await for (final _ in response.stream) {
        _returned++;
      }
      _queryEndedAt = verifier.clock.elapsed;
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  String _ms(Duration? d) => d == null ? '-' : '${d.inMilliseconds} ms';

  String _sinceTimeout(Duration? d) {
    final timedOutAt = _verifier?.timedOutAt;
    if (d == null || timedOutAt == null) return '-';
    final diff = d - timedOutAt;
    return diff.isNegative ? 'before timeout' : '+${diff.inMilliseconds} ms';
  }

  @override
  Widget build(BuildContext context) {
    final v = _verifier;
    final leaked = v?.startedAfterTimeout ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Verification after timeout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Queries many events with a timeout shorter than verification '
            'takes. Before the fix to issue #391, verification kept running '
            'after the timeout, and on web the timeout itself fired late '
            'because verification held the main thread. With the fix the '
            'timeout fires close to on time and "started after timeout" '
            'stays at 0 (native: at most the verifications already running).',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _relayController,
            decoration: const InputDecoration(
              labelText: 'Relay',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _limitController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Limit',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _timeoutController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Timeout (ms)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<_VerifierChoice>(
            initialValue: _choice,
            decoration: const InputDecoration(
              labelText: 'Verifier',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final c in _VerifierChoice.values)
                if (c.available)
                  DropdownMenuItem(value: c, child: Text(c.label)),
            ],
            onChanged:
                _running ? null : (c) => setState(() => _choice = c ?? _choice),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _running ? null : _run,
            child: Text(_running ? 'Running…' : 'Run query'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (v != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row(
                      'Timed out',
                      v.timedOutAt == null
                          ? (_running ? 'not yet' : 'no (raise limit)')
                          : 'yes, at ${_ms(v.timedOutAt)} '
                              '(${v.timedOutAt!.inMilliseconds - _timeoutMs} '
                              'ms late)',
                    ),
                    _row('Query ended', _ms(_queryEndedAt)),
                    _row('Events returned', '$_returned'),
                    _row('Verify started', '${v.started}'),
                    _row('Verify finished', '${v.finished}'),
                    const Divider(),
                    _row(
                      'Started after timeout',
                      '$leaked',
                      highlight: leaked > 0,
                    ),
                    _row('Finished after timeout', '${v.finishedAfterTimeout}'),
                    _row(
                      'Last verify started',
                      _sinceTimeout(v.lastStartedAt),
                    ),
                    _row(
                      'Last verify finished',
                      _sinceTimeout(v.lastFinishedAt),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool highlight = false}) {
    final style = highlight
        ? TextStyle(
            color: Theme.of(context).colorScheme.error,
            fontWeight: FontWeight.bold,
          )
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
