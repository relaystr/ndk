import 'package:material_ui/material_ui.dart';

import 'gossip_demo.dart';
import 'gossip_widgets.dart';

/// Writes a post, or a reply or reaction to the post that is open in [demo],
/// and shows where it goes.
class GossipComposer extends StatefulWidget {
  const GossipComposer({
    super.key,
    required this.demo,
    required this.action,
    required this.text,
    required this.onPublished,
  });

  final GossipDemo demo;
  final GossipDemoAction action;

  /// Holds what is written. Kept by the owner, so that it outlives this.
  final TextEditingController text;

  /// called with the text that was published
  final ValueChanged<String> onPublished;

  @override
  State<GossipComposer> createState() => _GossipComposerState();
}

class _GossipComposerState extends State<GossipComposer> {
  bool _isPlanning = false;

  GossipDemo get _demo => widget.demo;
  GossipDemoAction get _action => widget.action;
  String get _content => widget.text.text.trim();

  Future<void> _preview() async {
    setState(() => _isPlanning = true);
    await _demo.preview(_action, _content);
    if (mounted) setState(() => _isPlanning = false);
  }

  Future<void> _publish() async {
    final content = _content;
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
    if (!(confirmed ?? false) || !isStill) return;
    await _demo.publish(_action, content);
    if (_demo.publishError == null) widget.onPublished(content);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_demo, widget.text]),
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: _demo.account == null ? const [] : _children(context),
    ),
  );

  List<Widget> _children(BuildContext context) {
    final target = _demo.target;
    final delivery = _demo.delivery;
    final isReaction = _action == GossipDemoAction.reaction;
    final isReady = _content.isNotEmpty && !_isPlanning && !_demo.isPublishing;
    return [
      Explanation(switch (_action) {
        GossipDemoAction.reply =>
          'Goes to your outboxes and to the inboxes of everybody in the '
              'conversation it tags.',
        GossipDemoAction.reaction =>
          'Goes to your outboxes and to the inboxes of the author.',
        GossipDemoAction.note => 'Goes to your outboxes only.',
      }),
      if (_action != GossipDemoAction.note && target != null) ...[
        const SizedBox(height: 12),
        ReplyAudienceView(
          audience: _demo.audienceOf(target),
          nameOf: _demo.nameOf,
          inboxesOf: _demo.inboxesOf,
          isReaction: isReaction,
          usesHints: _demo.useSuggestedRelays,
          ownPubkey: _demo.account?.pubkey,
        ),
      ],
      const SizedBox(height: 12),
      TextField(
        controller: widget.text,
        autofocus: true,
        maxLines: isReaction ? 1 : 3,
        decoration: InputDecoration(
          labelText: isReaction ? 'Reaction' : 'Text',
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
        const Explanation(
          'This account cannot sign, so it can only show relays.',
        ),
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
}
