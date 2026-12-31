import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'network_settings.dart';

/// Switches the whole app between the engine and the pipelines with gossip.
class NetworkPage extends StatefulWidget {
  const NetworkPage({super.key, required this.active, required this.store});

  /// what the app was started with
  final NetworkSettings active;

  final NetworkSettingsStore store;

  @override
  State<NetworkPage> createState() => _NetworkPageState();
}

class _NetworkPageState extends State<NetworkPage> {
  NetworkSettings? _saved;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.store.load();
    if (mounted) setState(() => _saved = saved);
  }

  Future<void> _save(NetworkSettings settings) async {
    final previous = _saved;
    setState(() {
      _saved = settings;
      _isSaving = true;
      _error = null;
    });
    String? error;
    try {
      await widget.store.save(settings);
    } catch (e) {
      error = 'Could not save this: $e';
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _error = error;
      if (error != null) _saved = previous;
    });
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    return Scaffold(
      appBar: AppBar(title: const Text('Engine or pipelines')),
      body: saved == null
          ? const Center(child: CircularProgressIndicator())
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: _settings(context, saved),
                ),
              ),
            ),
    );
  }

  List<Widget> _settings(BuildContext context, NetworkSettings saved) {
    final colors = Theme.of(context).colorScheme;
    final canChange = !_isSaving;
    final canChangeGossip = canChange && saved.usePipelines;
    return [
      Text(
        widget.active.usePipelines
            ? 'The app now runs on the pipelines with gossip.'
            : 'The app now runs on the engine.',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      if (saved != widget.active)
        const Card(
          child: ListTile(
            leading: Icon(Icons.restart_alt),
            title: Text('Restart to apply your changes'),
            subtitle: Text(
              kIsWeb ? 'Reload the page.' : 'Close the app and open it again.',
            ),
          ),
        ),
      if (_error case final error?)
        Text(error, style: TextStyle(color: colors.error)),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Pipelines with gossip'),
        subtitle: const Text(
          'For everything the app reads and publishes. Posts are read from the '
          'outboxes of their authors, replies and reactions reach the inboxes '
          'of the people they are for. Experimental.',
        ),
        value: saved.usePipelines,
        onChanged: canChange
            ? (value) => _save(saved.copyWith(usePipelines: value))
            : null,
      ),
      const SizedBox(height: 16),
      DropdownButtonFormField<bool>(
        key: ValueKey(saved.keepRelays),
        initialValue: saved.keepRelays,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Relays to read from',
          border: OutlineInputBorder(),
        ),
        items: const [
          DropdownMenuItem(
            value: false,
            child: Text('Chosen for each request'),
          ),
          DropdownMenuItem(value: true, child: Text('Kept between requests')),
        ],
        onChanged: canChangeGossip
            ? (value) => _save(saved.copyWith(keepRelays: value))
            : null,
      ),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Try relays that tags suggest'),
        subtitle: const Text(
          'Only when publishing to people without a relay list. '
          'This is useInferredRelays of Gossip.',
        ),
        value: saved.useSuggestedRelays,
        onChanged: canChangeGossip
            ? (value) => _save(saved.copyWith(useSuggestedRelays: value))
            : null,
      ),
    ];
  }
}
