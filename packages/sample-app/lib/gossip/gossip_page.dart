import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

import '../login_popup.dart';
import 'gossip_composer.dart';
import 'gossip_demo.dart';
import 'gossip_people.dart';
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

class _GossipViewState extends State<_GossipView> {
  late final GossipDemo _demo = widget.createDemo();
  late final _people = GossipPeople(
    ndkFlutter: widget.ndkFlutter,
    nameOf: _demo.nameOf,
    profileOf: _demo.profileOf,
  );
  final _texts = {
    GossipDemoAction.note: TextEditingController(),
    GossipDemoAction.reply: TextEditingController(),
    GossipDemoAction.reaction: TextEditingController(text: '🤙'),
  };

  GossipDemoRead _what = GossipDemoRead.posts;

  /// how the open post is responded to, null while it is only read
  GossipDemoAction? _response;

  /// The list of posts. Kept while an open post covers it, so that it is found
  /// again as it was left.
  Widget _feed = const SizedBox();

  @override
  void initState() {
    super.initState();
    _demo.addListener(_readIfEmpty);
    _readIfEmpty();
  }

  @override
  void dispose() {
    _demo.dispose();
    for (final text in _texts.values) {
      text.dispose();
    }
    super.dispose();
  }

  /// Reads when the page opens and after a login.
  void _readIfEmpty() {
    if (_demo.result == null) _read();
  }

  void _read() {
    final pubkey = _demo.account?.pubkey;
    if (pubkey != null) unawaited(_demo.read(_what, pubkey));
  }

  void _open(Nip01Event post) {
    _response = null;
    _texts[GossipDemoAction.reply]!.clear();
    unawaited(_demo.openPost(post));
  }

  void _goBack() {
    _response = null;
    _texts[GossipDemoAction.reply]!.clear();
    _demo.goBack();
  }

  void _respond(GossipDemoAction action) {
    setState(() => _response = _response == action ? null : action);
    _demo.discardPlan();
  }

  void _writePost() {
    _demo.discardPlan();
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (context) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('New post', style: Theme.of(context).textTheme.titleLarge),
              _composer(GossipDemoAction.note),
            ],
          ),
        ),
      ),
    );
  }

  Widget _composer(GossipDemoAction action) {
    final text = _texts[action]!;
    return GossipComposer(
      key: ValueKey(action),
      demo: _demo,
      action: action,
      text: text,
      onPublished: (content) {
        if (!mounted || action == GossipDemoAction.reaction) return;
        if (text.text.trim() == content) text.clear();
      },
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _demo,
    builder: (context, _) {
      final post = _demo.earlierLists > 0 ? _demo.target : null;
      if (post == null) _feed = _page('feed', _feedView());
      return PopScope(
        canPop: post == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _goBack();
        },
        child: Scaffold(
          appBar: AppBar(
            leading: post == null ? null : BackButton(onPressed: _goBack),
            title: const Text('Gossip'),
            actions: [
              IconButton(
                tooltip: 'Engine or pipelines',
                onPressed: widget.onSettings,
                icon: const Icon(Icons.settings),
              ),
            ],
          ),
          floatingActionButton: post != null || _demo.account == null
              ? null
              : FloatingActionButton(
                  tooltip: 'New post',
                  onPressed: _writePost,
                  child: const Icon(Icons.add),
                ),
          body: IndexedStack(
            index: post == null ? 0 : 1,
            children: [
              _feed,
              if (post != null)
                _page('post ${_demo.listId}', _openPostView(post)),
            ],
          ),
        ),
      );
    },
  );

  Widget _page(String name, List<Widget> children) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: ListView(
        key: PageStorageKey(name),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: children,
      ),
    ),
  );

  List<Widget> _feedView() {
    if (_demo.account == null) return _loginPrompt();
    final result = _demo.result;
    return [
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
        onSelectionChanged: (selected) {
          setState(() => _what = selected.single);
          _read();
        },
      ),
      Explanation(switch (_what) {
        GossipDemoRead.posts => 'Read from your outboxes.',
        GossipDemoRead.follows =>
          'Read from the outboxes of everybody you follow.',
        GossipDemoRead.mentions =>
          'Everything that mentions you, read from your inboxes.',
      }),
      if (_what != GossipDemoRead.mentions) ...[
        const SizedBox(height: 12),
        SegmentedButton<GossipDemoFilter>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: GossipDemoFilter.threads,
              label: Text('New threads'),
            ),
            ButtonSegment(
              value: GossipDemoFilter.conversations,
              label: Text('Conversations'),
            ),
          ],
          selected: {_demo.filter},
          onSelectionChanged: (selected) => _demo.filter = selected.single,
        ),
      ],
      if (result != null) ..._posts(result, 'No posts found.'),
    ];
  }

  List<Widget> _openPostView(Nip01Event post) => [
    GossipNote(
      event: post,
      people: _people,
      parent: _parentOf(post),
      tagged: taggedIn(post),
      isWhole: true,
      actions: [
        for (final (action, icon, label) in const [
          (GossipDemoAction.reply, Icons.reply, 'Reply'),
          (GossipDemoAction.reaction, Icons.add_reaction_outlined, 'React'),
        ])
          TextButton.icon(
            onPressed: _demo.isPublishing ? null : () => _respond(action),
            icon: Icon(icon),
            label: Text(label),
          ),
      ],
    ),
    if (_response case final action?)
      Card.outlined(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                action == GossipDemoAction.reply
                    ? 'Your reply'
                    : 'Your reaction',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              _composer(action),
            ],
          ),
        ),
      ),
    if (_demo.result case final result?) ..._posts(result, 'No replies found.'),
  ];

  List<Widget> _posts(GossipReadResult result, String none) {
    final shown = _demo.shownPosts;
    return [
      ReadRelaysView(
        result: result,
        bootstrapRelays: _demo.bootstrapRelays,
        nameOf: _demo.nameOf,
      ),
      const SizedBox(height: 8),
      if (shown.length < result.events.length)
        Explanation(
          'Showing ${shown.length} of ${result.events.length} loaded posts.',
        ),
      for (final post in shown) _post(post),
      if (result.isDone && result.error == null && result.events.isEmpty)
        Text(none),
    ];
  }

  Widget _post(Nip01Event post) {
    final key = ValueKey(post.id);
    final isPassedOn = isRepost(post);
    final event = isPassedOn ? _demo.originalOf(post) : post;
    if (event == null) {
      return MissingRepost(
        key: key,
        repostedBy: post.pubKey,
        people: _people,
        isLoading: !_demo.isOriginalMissing(post),
      );
    }
    return GossipNote(
      key: key,
      event: event,
      people: _people,
      repostedBy: isPassedOn ? post.pubKey : null,
      parent: _parentOf(event),
      tagged: taggedIn(event),
      onOpen: () => _open(event),
    );
  }

  /// Shows what [post] answers, unless that is the open post.
  Widget? _parentOf(Nip01Event post) {
    final id = parentIn(post)?.id;
    if (id == null || id == _demo.target?.id) return null;
    return ParentNote(
      event: _demo.parentOf(post),
      people: _people,
      isMissing: _demo.isParentMissing(post),
      onOpen: _open,
    );
  }

  List<Widget> _loginPrompt() => [
    const Text(
      'Log in to read your posts, mentions and the posts of the people you '
      'follow. A public key is enough.',
    ),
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
}
