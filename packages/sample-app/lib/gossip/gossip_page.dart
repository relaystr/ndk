import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

import '../login_popup.dart';
import 'gossip_demo.dart';
import 'gossip_widgets.dart';
import 'reply_audience.dart';
import 'reposted.dart';

/// Shows how gossip routing reads from outboxes and delivers to inboxes.
class GossipPage extends StatelessWidget {
  const GossipPage({
    super.key,
    required this.ndkFlutter,
    required this.createDemo,
    required this.onSettings,
  });

  final NdkFlutter ndkFlutter;

  /// Creates what this shows, null while the app does not route with gossip.
  final GossipDemo Function()? createDemo;

  /// opens the settings that turn gossip on
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) => switch (createDemo) {
    final createDemo? => _GossipView(
      ndkFlutter: ndkFlutter,
      createDemo: createDemo,
      onSettings: onSettings,
    ),
    null => Scaffold(
      appBar: AppBar(title: const Text('Gossip')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'The app runs on the engine. Gossip routing needs the '
                  'pipelines.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onSettings,
                  icon: const Icon(Icons.settings),
                  label: const Text('Choose pipelines'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  };
}

class _GossipView extends StatefulWidget {
  const _GossipView({
    required this.ndkFlutter,
    required this.createDemo,
    required this.onSettings,
  });

  final NdkFlutter ndkFlutter;
  final GossipDemo Function() createDemo;
  final VoidCallback onSettings;

  @override
  State<_GossipView> createState() => _GossipViewState();
}

class _GossipViewState extends State<_GossipView>
    with SingleTickerProviderStateMixin {
  late final GossipDemo _demo;
  late final TabController _tabs;
  final _reference = TextEditingController();
  final _content = TextEditingController(text: 'Hello from the NDK demo');
  final _reaction = TextEditingController(text: '🤙');

  GossipDemoRead _what = GossipDemoRead.posts;
  GossipDemoAction _action = GossipDemoAction.reply;
  String? _referenceError;
  bool _isLoadingReference = false;
  bool _isPlanning = false;

  /// the list with the post that is responded to on a screen of its own
  GossipReadResult? _respondingIn;

  /// The screen with the tabs. Kept while another one covers it, so that it is
  /// found again as it was left.
  Widget _root = const SizedBox();

  @override
  void initState() {
    super.initState();
    _demo = widget.createDemo();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _demo.dispose();
    _reference.dispose();
    _content.dispose();
    _reaction.dispose();
    super.dispose();
  }

  TextEditingController get _text =>
      _action == GossipDemoAction.reaction ? _reaction : _content;

  bool get _needsTarget => _action != GossipDemoAction.note;

  void _read() {
    final pubkey = _demo.account?.pubkey;
    if (pubkey != null) unawaited(_demo.read(_what, pubkey));
  }

  void _respondTo(Nip01Event event) {
    setState(() {
      _respondingIn = _demo.result;
      _action = event.kind == Nip01Event.kTextNodeKind
          ? GossipDemoAction.reply
          : GossipDemoAction.reaction;
    });
    _demo.choose(event);
  }

  /// Whether a post picked from the list shown is responded to.
  bool get _isResponding =>
      _respondingIn != null && identical(_respondingIn, _demo.result);

  /// Leaves the screen that covers the root one, null while there is none.
  VoidCallback? get _back => _isResponding
      ? () => setState(() => _respondingIn = null)
      : (_demo.earlierLists > 0 ? _demo.goBack : null);

  Future<void> _loadReference() async {
    setState(() {
      _isLoadingReference = true;
      _referenceError = null;
    });
    final found = await _demo.chooseReference(_reference.text);
    if (!mounted) return;
    setState(() {
      _isLoadingReference = false;
      _referenceError = found ? null : 'No event found for this reference';
      if (found &&
          _action == GossipDemoAction.reply &&
          _demo.target?.kind != Nip01Event.kTextNodeKind) {
        _action = GossipDemoAction.reaction;
      }
    });
  }

  Future<void> _preview() async {
    setState(() => _isPlanning = true);
    await _demo.preview(_action, _text.text.trim());
    if (mounted) setState(() => _isPlanning = false);
  }

  Future<void> _publish() async {
    final shown = _demo.delivery;
    final relays = [
      for (final target in shown?.targets ?? const [])
        shortRelay(target.target.relayUrl),
    ];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish this?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CommaList(relays, lead: 'It goes to '),
              const SizedBox(height: 12),
              const Text(
                'This is a real event, signed with your account. Anybody can '
                'read it, and relays may keep it even if you delete it later.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Publish'),
          ),
        ],
      ),
    );
    final isStill =
        mounted &&
        identical(_demo.delivery, shown) &&
        _demo.isPreview &&
        !_demo.isPublishing;
    if ((confirmed ?? false) && isStill) {
      await _demo.publish(_action, _text.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _demo,
    builder: (context, _) {
      final back = _back;
      if (back == null) _root = _rootScreen(context);
      return PopScope(
        canPop: back == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back?.call();
        },
        child: IndexedStack(
          index: back == null ? 0 : 1,
          children: [
            _root,
            if (back != null)
              Scaffold(
                appBar: AppBar(
                  leading: BackButton(onPressed: back),
                  title: Text(_isResponding ? 'Respond' : 'Replies'),
                ),
                body: _isResponding
                    ? _page('respond', _publishTab(context))
                    : _page('read ${_demo.listId}', _readTab(context)),
              ),
          ],
        ),
      );
    },
  );

  Widget _rootScreen(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Gossip'),
      actions: [
        IconButton(
          tooltip: 'Engine or pipelines',
          onPressed: widget.onSettings,
          icon: const Icon(Icons.settings),
        ),
      ],
      bottom: TabBar(
        controller: _tabs,
        tabs: const [
          Tab(text: 'Read'),
          Tab(text: 'Publish'),
        ],
      ),
    ),
    body: TabBarView(
      controller: _tabs,
      children: [
        _page('read ${_demo.listId}', _readTab(context)),
        _page('publish', _publishTab(context)),
      ],
    ),
  );

  Widget _page(String name, List<Widget> children) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: ListView(
        key: PageStorageKey(name),
        padding: const EdgeInsets.all(16),
        children: children,
      ),
    ),
  );

  List<Widget> _readTab(BuildContext context) {
    final result = _demo.result;
    final relayList = _demo.relayList;
    final shown = _demo.shownPosts;
    if (_demo.account == null) {
      return _loginPrompt(
        'Log in to read your posts, mentions and the posts of the people you '
        'follow. A public key is enough.',
      );
    }
    return [
      if (_demo.earlierLists == 0) ...[
        SegmentedButton<GossipDemoRead>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: GossipDemoRead.posts, label: Text('Posts')),
            ButtonSegment(
              value: GossipDemoRead.follows,
              label: Text('Follows feed'),
            ),
            ButtonSegment(
              value: GossipDemoRead.mentions,
              label: Text('Mentions'),
            ),
          ],
          selected: {_what},
          onSelectionChanged: (selected) =>
              setState(() => _what = selected.single),
        ),
        _explanation(switch (_what) {
          GossipDemoRead.posts => 'Read from your outboxes.',
          GossipDemoRead.follows =>
            'Read from the outboxes of everybody you follow.',
          GossipDemoRead.mentions => 'Read from your inboxes.',
        }),
        const SizedBox(height: 12),
        SegmentedButton<GossipDemoFilter>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: GossipDemoFilter.all, label: Text('All')),
            ButtonSegment(
              value: GossipDemoFilter.roots,
              label: Text('Root posts'),
            ),
            ButtonSegment(
              value: GossipDemoFilter.replies,
              label: Text('Replies'),
            ),
          ],
          selected: {_demo.filter},
          onSelectionChanged: (selected) => _demo.filter = selected.single,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<GossipDemoRouting>(
          initialValue: _demo.routing,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Relays',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: GossipDemoRouting.gossip,
              child: Text('Gossip'),
            ),
            DropdownMenuItem(
              value: GossipDemoRouting.bootstrapOnly,
              child: Text('Bootstrap relays only'),
            ),
          ],
          onChanged: (routing) {
            if (routing != null) _demo.routing = routing;
          },
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: result != null && !result.isDone ? null : _read,
          icon: const Icon(Icons.download),
          label: const Text('Load'),
        ),
      ],
      if (relayList != null)
        RelayListView(relayList: relayList, nameOf: _demo.nameOf),
      if (result != null) ...[
        ReadRelaysView(
          result: result,
          bootstrapRelays: _demo.bootstrapRelays,
          nameOf: _demo.nameOf,
        ),
        const SizedBox(height: 8),
        if (shown.length < result.events.length)
          _explanation(
            'Showing ${shown.length} of ${result.events.length} loaded posts.',
          ),
        for (final post in shown) _post(post),
        if (result.isDone && result.error == null && result.events.isEmpty)
          const Text('No posts found on these relays.'),
      ],
    ];
  }

  Widget _post(Nip01Event post) {
    final key = ValueKey(post.id);
    final repostedBy = isRepost(post) ? _demo.nameOf(post.pubKey) : null;
    final event = repostedBy == null ? post : _demo.originalOf(post);
    if (event == null) {
      return MissingRepost(
        key: key,
        repostedBy: repostedBy ?? '',
        isLoading: !_demo.isOriginalMissing(post),
      );
    }
    final tagged = taggedIn(event);
    return GossipNote(
      key: key,
      event: event,
      repostedBy: repostedBy,
      nameOf: _demo.nameOf,
      details: tagged.isEmpty
          ? null
          : TaggedPeople(tagged, nameOf: _demo.nameOf),
      onReplies: () => _demo.readReplies(event),
      onRespond: () => _respondTo(event),
    );
  }

  List<Widget> _publishTab(BuildContext context) {
    final target = _demo.target;
    final audience = target == null ? null : _demo.audienceOf(target);
    final delivery = _demo.delivery;
    final cannotReply =
        target != null && target.kind != Nip01Event.kTextNodeKind;
    final isReady =
        _text.text.trim().isNotEmpty &&
        (!_needsTarget || target != null) &&
        !_isPlanning &&
        !_isLoadingReference &&
        !_demo.isPublishing;
    if (_demo.account == null) {
      return _loginPrompt(
        'Log in to see where a reply or reaction of yours would go. '
        'A public key is enough to look, publishing needs a signer.',
      );
    }
    return [
      SegmentedButton<GossipDemoAction>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
            value: GossipDemoAction.reply,
            label: const Text('Reply'),
            enabled: !cannotReply,
          ),
          const ButtonSegment(
            value: GossipDemoAction.reaction,
            label: Text('Reaction'),
          ),
          const ButtonSegment(
            value: GossipDemoAction.note,
            label: Text('Note'),
          ),
        ],
        selected: {_action},
        onSelectionChanged: _demo.isPublishing
            ? null
            : (selected) {
                setState(() => _action = selected.single);
                _demo.discardPlan();
              },
      ),
      _explanation(switch (_action) {
        GossipDemoAction.reply =>
          'Goes to your outboxes and to the inboxes of everybody in the '
              'conversation it tags.',
        GossipDemoAction.reaction =>
          'Goes to your outboxes and to the inboxes of the author.',
        GossipDemoAction.note => 'Goes to your outboxes only.',
      }),
      if (_needsTarget) ...[
        const SizedBox(height: 12),
        if (target != null && audience != null)
          GossipNote(
            event: target,
            nameOf: _demo.nameOf,
            details: ReplyAudienceView(
              audience: audience,
              nameOf: _demo.nameOf,
              inboxesOf: _demo.inboxesOf,
              isReaction:
                  _action == GossipDemoAction.reaction || !audience.canReply,
              usesHints: _demo.useSuggestedRelays,
              ownPubkey: _demo.account?.pubkey,
            ),
          )
        else
          const Text('Pick a post on the Read tab, or paste a reference.'),
        if (!_isResponding) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _reference,
            decoration: InputDecoration(
              labelText: target == null ? 'Post' : 'Another post',
              hintText: 'nevent1… or note1…',
              errorText: _referenceError,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: 'Find post',
                onPressed: _isLoadingReference || _demo.isPublishing
                    ? null
                    : _loadReference,
                icon: _isLoadingReference
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
              ),
            ),
            enabled: !_demo.isPublishing,
            onSubmitted: (_) => _loadReference(),
          ),
        ],
      ],
      const SizedBox(height: 12),
      TextField(
        key: ValueKey(_text),
        controller: _text,
        maxLines: _action == GossipDemoAction.reaction ? 1 : 3,
        decoration: InputDecoration(
          labelText: _action == GossipDemoAction.reaction ? 'Reaction' : 'Text',
          border: const OutlineInputBorder(),
        ),
        enabled: !_demo.isPublishing,
        onChanged: (_) => _demo.discardPlan(),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.tonalIcon(
            onPressed: isReady ? _preview : null,
            icon: const Icon(Icons.route),
            label: const Text('Show relays'),
          ),
          FilledButton.icon(
            onPressed:
                isReady &&
                    _demo.canPublish &&
                    _demo.isPreview &&
                    (delivery?.targets.isNotEmpty ?? false)
                ? _publish
                : null,
            icon: const Icon(Icons.send),
            label: const Text('Publish'),
          ),
        ],
      ),
      if (!_demo.canPublish)
        _explanation('This account cannot sign, so it can only show relays.'),
      if (_isPlanning || _demo.isPublishing)
        const Padding(
          padding: EdgeInsets.only(top: 16),
          child: LinearProgressIndicator(),
        ),
      if (_demo.publishError case final error?) ErrorNotice(error),
      if (delivery != null)
        DeliveryView(
          delivery: delivery,
          isPreview: _demo.isPreview,
          nameOf: _demo.nameOf,
        ),
    ];
  }

  List<Widget> _loginPrompt(String reason) => [
    Text(reason),
    const SizedBox(height: 12),
    Align(
      alignment: Alignment.centerLeft,
      child: FilledButton.icon(
        onPressed: () => showNLoginPopup(
          context: context,
          ndkFlutter: widget.ndkFlutter,
          onLoggedIn: () {},
        ),
        icon: const Icon(Icons.login),
        label: const Text('Log in'),
      ),
    ),
  ];

  Widget _explanation(String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}
