import 'package:material_ui/material_ui.dart';
import 'package:ndk/ndk.dart';

import '../network/network_settings.dart';
import 'gossip_demo.dart';
import 'gossip_people.dart';
import 'post_content.dart';
import 'reply_audience.dart';

String shortRelay(String url) =>
    url.replaceFirst(RegExp('^wss?://'), '').replaceFirst(RegExp(r'/$'), '');

String counted(int count, String one, String many) =>
    '$count ${count == 1 ? one : many}';

/// The names of [pubkeys], those only known by their npub last.
List<String> namesOf(
  Iterable<String> pubkeys,
  String Function(String pubkey) nameOf,
) => namedFirst(pubkeys, nameOf).map(nameOf).toList();

/// Items separated by commas. Of many only the first are shown until tapped.
class CommaList extends StatefulWidget {
  const CommaList(
    this.items, {
    super.key,
    this.lead = '',
    this.trail = '',
    this.limit = 8,
  });

  final Iterable<String> items;
  final String lead;
  final String trail;
  final int limit;

  @override
  State<CommaList> createState() => _CommaListState();
}

class _CommaListState extends State<CommaList> {
  bool _showsAll = false;

  @override
  Widget build(BuildContext context) {
    final items = widget.items.toList();
    final isLong = items.length > widget.limit + 1;
    final shown = isLong && !_showsAll ? items.take(widget.limit) : items;
    final text = Text.rich(
      TextSpan(
        text: '${widget.lead}${shown.join(', ')}',
        children: [
          if (isLong)
            TextSpan(
              text: _showsAll
                  ? ' show less'
                  : ' and ${items.length - shown.length} more',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          TextSpan(text: widget.trail),
        ],
      ),
    );
    if (!isLong) return text;
    return InkWell(
      onTap: () => setState(() => _showsAll = !_showsAll),
      child: text,
    );
  }
}

/// A section with a heading.
class GossipSection extends StatelessWidget {
  const GossipSection({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          if (subtitle case final subtitle?)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

/// How a request went. The relays it was sent to, for whom, and how they
/// answered are only shown once tapped.
class ReadRelaysView extends StatelessWidget {
  const ReadRelaysView({
    super.key,
    required this.result,
    required this.bootstrapRelays,
    required this.nameOf,
  });

  final GossipReadResult result;
  final List<String> bootstrapRelays;
  final String Function(String pubkey) nameOf;

  @override
  Widget build(BuildContext context) {
    final people = result.people.length;
    final took = result.took;
    final relays = result.relays.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return GossipSection(
      title: result.title,
      subtitle: [
        if (people > 0)
          'answers for ${result.answeredPeople.length} of '
              '${counted(people, 'person', 'people')}',
        counted(result.events.length, 'post', 'posts'),
        if (took != null)
          '${(took.inMilliseconds / 1000).toStringAsFixed(1)} s'
        else
          'loading',
      ].join(' · '),
      children: [
        if (!result.isDone) const LinearProgressIndicator(),
        if (result.error case final error?) ErrorNotice('$error'),
        if (result.isDone) ...[
          if (result.people.difference(result.answeredPeople)
              case final unanswered when unanswered.isNotEmpty)
            CommaList(namesOf(unanswered, nameOf), lead: 'No answer for '),
          if (result.withoutRelayList.isNotEmpty)
            CommaList(
              namesOf(result.withoutRelayList, nameOf),
              lead: 'Without a relay list: ',
            ),
        ],
        if (relays.isNotEmpty)
          ExpansionTile(
            key: const PageStorageKey('read relays'),
            leading: const Icon(Icons.manage_search),
            title: Text(
              '${result.isDone ? 'Searched' : 'Searching'} '
              '${counted(relays.length, 'relay', 'relays')} '
              'for ${result.wanted}',
            ),
            dense: true,
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            children: [
              for (final MapEntry(key: url, value: users) in relays)
                _relay(context, url, users),
            ],
          ),
      ],
    );
  }

  Widget _relay(BuildContext context, String url, Set<String> users) {
    final outcome = result.outcomes[url];
    final (icon, color, label) = _requestStatus(context, outcome);
    final details = [
      label,
      if (result.replacements.contains(url)) 'took over for a failed relay',
      if (bootstrapRelays.any((relay) => shortRelay(relay) == shortRelay(url)))
        'bootstrap relay',
      if (outcome?.message case final message? when message.isNotEmpty) message,
    ].join(' · ');
    return ListTile(
      key: ValueKey(url),
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color, semanticLabel: label),
      title: Text(shortRelay(url)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
          if (users.isNotEmpty) CommaList(namesOf(users, nameOf), lead: 'for '),
        ],
      ),
    );
  }

  static (IconData, Color, String) _requestStatus(
    BuildContext context,
    RelayRequestOutcome? outcome,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return switch (outcome?.status) {
      null || RelayRequestStatus.pending => (
        Icons.more_horiz,
        scheme.onSurfaceVariant,
        'waiting',
      ),
      RelayRequestStatus.eose => (
        Icons.check_circle,
        scheme.primary,
        'answered',
      ),
      RelayRequestStatus.closed => (Icons.block, scheme.error, 'refused'),
      RelayRequestStatus.disconnected => (
        Icons.link_off,
        scheme.error,
        'connection lost',
      ),
      RelayRequestStatus.timedOut => (
        Icons.timer_off,
        scheme.error,
        'timed out',
      ),
      RelayRequestStatus.notSent => (
        Icons.cloud_off,
        scheme.error,
        'not reachable',
      ),
    };
  }
}

/// Where an event goes and for whom, and whether it arrived.
class DeliveryView extends StatelessWidget {
  const DeliveryView({
    super.key,
    required this.delivery,
    required this.isPreview,
    required this.nameOf,
  });

  final BroadcastDelivery delivery;
  final bool isPreview;
  final String Function(String pubkey) nameOf;

  @override
  Widget build(BuildContext context) {
    final recipients = delivery.recipients.keys;
    return GossipSection(
      title: isPreview ? 'Where it would go' : 'Where it went',
      subtitle: isPreview
          ? 'Nothing has been sent yet.'
          : delivery.isFinal
          ? 'Every relay is accounted for.'
          : 'Waiting for the relays.',
      children: [
        _Coverage(
          icon: Icons.outbox,
          who: Text(
            delivery.origin == BroadcastPlanOrigin.gossip
                ? 'Your outboxes'
                : 'Bootstrap relays',
          ),
          targets: _targetsFor((reason) => _ownRoles.contains(reason.role)),
          isPreview: isPreview,
        ),
        for (final pubkey in recipients)
          _Coverage(
            icon: Icons.inbox,
            who: Row(
              children: [
                const Text('Inboxes of '),
                Flexible(child: PersonName(nameOf(pubkey))),
              ],
            ),
            targets: _targetsFor(
              (reason) =>
                  reason.role == BroadcastTargetRole.inbox &&
                  reason.pubkey == pubkey,
            ),
            isPreview: isPreview,
            missing: delivery.leftOutRecipients.contains(pubkey)
                ? 'left out, too many recipients or relays'
                : 'no relay list found',
            suggested: _targetsFor(
              (reason) =>
                  reason.role == BroadcastTargetRole.inferredInbox &&
                  reason.pubkey == pubkey,
            ),
          ),
        if (recipients.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Nobody else is notified.'),
          ),
        if (delivery.unresolvedReferences.isNotEmpty)
          CommaList(
            delivery.unresolvedReferences.map(_shortNote),
            lead: 'Unknown author of ',
          ),
        const Divider(height: 24),
        for (final target in delivery.targets) _target(context, target),
      ],
    );
  }

  static const _ownRoles = {
    BroadcastTargetRole.explicit,
    BroadcastTargetRole.configured,
    BroadcastTargetRole.outbox,
  };

  List<BroadcastTargetDelivery> _targetsFor(
    bool Function(BroadcastTargetReason reason) isMeant,
  ) => [
    for (final target in delivery.targets)
      if (target.target.reasons.any(isMeant)) target,
  ];

  static String _shortNote(String id) {
    final note = Nip19.encodeNoteId(id);
    return '${note.substring(0, 10)}…${note.substring(note.length - 4)}';
  }

  Widget _target(BuildContext context, BroadcastTargetDelivery target) {
    final scheme = Theme.of(context).colorScheme;
    final outcome = target.outcome;
    final (icon, color, label) = switch (outcome?.status) {
      null when isPreview => (Icons.dns, scheme.onSurfaceVariant, 'not sent'),
      null => (Icons.more_horiz, scheme.onSurfaceVariant, 'waiting'),
      RelayPublishStatus.accepted => (
        Icons.check_circle,
        scheme.primary,
        'accepted',
      ),
      RelayPublishStatus.rejected => (Icons.block, scheme.error, 'rejected'),
      RelayPublishStatus.authRefused => (
        Icons.lock,
        scheme.error,
        'wants authentication',
      ),
      RelayPublishStatus.timedOut => (
        Icons.timer_off,
        scheme.error,
        'timed out',
      ),
      RelayPublishStatus.disconnected => (
        Icons.link_off,
        scheme.error,
        'connection lost',
      ),
      RelayPublishStatus.notSent => (
        Icons.cloud_off,
        scheme.error,
        'not reachable',
      ),
    };
    final reasons = target.target.reasons;
    Iterable<String> namesFor(BroadcastTargetRole role) => [
      for (final reason in reasons)
        if (reason.role == role) nameOf(reason.pubkey ?? ''),
    ];
    final readers = namesFor(BroadcastTargetRole.inbox);
    final suggestedFor = namesFor(BroadcastTargetRole.inferredInbox);
    final details = [
      if (!isPreview) label,
      if (reasons.any((reason) => reason.role == BroadcastTargetRole.outbox))
        'your outbox',
      if (reasons.any(
        (reason) => reason.role == BroadcastTargetRole.configured,
      ))
        'bootstrap relay',
      if (outcome?.message case final message? when message.isNotEmpty) message,
    ];
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color, semanticLabel: label),
      title: Text(shortRelay(target.target.relayUrl)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (details.isNotEmpty)
            Text(
              details.join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          if (readers.isNotEmpty) CommaList(readers, lead: 'inbox of '),
          if (suggestedFor.isNotEmpty)
            CommaList(suggestedFor, lead: 'suggested by a tag for '),
        ],
      ),
    );
  }
}

class _Coverage extends StatelessWidget {
  const _Coverage({
    required this.icon,
    required this.who,
    required this.targets,
    required this.isPreview,
    this.missing = 'none',
    this.suggested = const [],
  });

  final IconData icon;
  final Widget who;
  final List<BroadcastTargetDelivery> targets;
  final bool isPreview;
  final String missing;

  /// relays tried because tags suggest them
  final List<BroadcastTargetDelivery> suggested;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final coverage = BroadcastCoverage.of(targets);
    final failed =
        targets.isEmpty ||
        !isPreview && !coverage.isReached && coverage.pending == 0;
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        icon,
        color: failed
            ? scheme.error
            : coverage.isReached
            ? scheme.primary
            : scheme.onSurfaceVariant,
      ),
      title: who,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (targets.isEmpty)
            Text(missing)
          else if (isPreview)
            CommaList(_urls(targets))
          else ...[
            _outcome('accepted by ', (target) => target.isAccepted),
            _outcome('waiting for ', (target) => target.isPending),
            _outcome(
              'not accepted by ',
              (target) => !target.isAccepted && !target.isPending,
            ),
          ],
          if (suggested.isNotEmpty)
            CommaList(_urls(suggested), lead: 'tags suggest '),
        ],
      ),
    );
  }

  static Iterable<String> _urls(Iterable<BroadcastTargetDelivery> targets) =>
      targets.map((target) => shortRelay(target.target.relayUrl));

  Widget _outcome(
    String lead,
    bool Function(BroadcastTargetDelivery target) isMeant,
  ) {
    final matching = targets.where(isMeant);
    return matching.isEmpty
        ? const SizedBox.shrink()
        : CommaList(_urls(matching), lead: lead);
  }
}

/// A post with what can be done with it.
class GossipNote extends StatelessWidget {
  const GossipNote({
    super.key,
    required this.event,
    required this.people,
    this.repostedBy,
    this.parent,
    this.tagged = const {},
    this.isWhole = false,
    this.onOpen,
    this.actions = const [],
  });

  final Nip01Event event;
  final GossipPeople people;

  /// who passed it on
  final String? repostedBy;

  /// shows the post it answers
  final Widget? parent;
  final Set<String> tagged;

  /// whether to show all of its text
  final bool isWhole;

  /// opens it, null if it is open
  final VoidCallback? onOpen;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 4),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (repostedBy case final pubkey?)
              _RepostedBy(pubkey, people: people),
            if (parent case final parent?) ...[
              parent,
              const SizedBox(height: 8),
            ],
            PersonLink(event.pubKey, people: people, radius: 18, isBold: true),
            const SizedBox(height: 4),
            PostContent(event.content, isWhole: isWhole),
            if (tagged.isNotEmpty) ...[
              const Divider(height: 20),
              TaggedPeople(tagged, people: people),
            ],
            if (onOpen != null || actions.isNotEmpty)
              Wrap(
                spacing: 8,
                children: [
                  if (onOpen != null)
                    TextButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.forum_outlined),
                      label: const Text('Open post'),
                    ),
                  ...actions,
                ],
              ),
          ],
        ),
      ),
    ),
  );
}

/// The post that another one answers, shown within that one.
class ParentNote extends StatelessWidget {
  const ParentNote({
    super.key,
    required this.event,
    required this.people,
    required this.isMissing,
    required this.onOpen,
  });

  /// null while or as long as it is not found
  final Nip01Event? event;
  final GossipPeople people;

  /// whether it was looked for in vain
  final bool isMissing;
  final ValueChanged<Nip01Event> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final event = this.event;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: event == null ? null : () => onOpen(event),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: scheme.primary, width: 3)),
          ),
          child: DefaultTextStyle.merge(
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            child: event == null
                ? Text(
                    isMissing
                        ? 'The post it replies to was not found'
                        : 'Loading the post it replies to',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('In reply to '),
                          Flexible(
                            child: PersonLink(event.pubKey, people: people),
                          ),
                        ],
                      ),
                      PostContent(event.content),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Stands in for a reposted note that is not loaded.
class MissingRepost extends StatelessWidget {
  const MissingRepost({
    super.key,
    required this.repostedBy,
    required this.people,
    required this.isLoading,
  });

  final String repostedBy;
  final GossipPeople people;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 4),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RepostedBy(repostedBy, people: people),
          const SizedBox(height: 8),
          Text(isLoading ? 'Loading the post' : 'The post was not found'),
        ],
      ),
    ),
  );
}

class _RepostedBy extends StatelessWidget {
  const _RepostedBy(this.pubkey, {required this.people});

  final String pubkey;
  final GossipPeople people;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return DefaultTextStyle.merge(
      style: theme.textTheme.bodySmall?.copyWith(color: color),
      child: Row(
        children: [
          Icon(Icons.repeat, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(child: PersonLink(pubkey, people: people)),
          const Text('reposted'),
        ],
      ),
    );
  }
}

/// Who gets a response in their inboxes, and what else decides on its relays.
class ReplyAudienceView extends StatelessWidget {
  const ReplyAudienceView({
    super.key,
    required this.audience,
    required this.nameOf,
    required this.inboxesOf,
    this.isReaction = false,
    this.usesHints = false,
    this.ownPubkey,
  });

  final ReplyAudience audience;
  final String Function(String pubkey) nameOf;
  final List<String>? Function(String pubkey) inboxesOf;

  /// whether the response is a reaction, which is only for the author
  final bool isReaction;
  final bool usesHints;
  final String? ownPubkey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ReplyAudience(:rootAuthor, :tagged, :leftOut, :relayHints) = audience;
    return DefaultTextStyle.merge(
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isReaction
                ? 'A reaction reaches the inboxes of'
                : 'A reply reaches the inboxes of',
            style: theme.textTheme.labelMedium,
          ),
          const SizedBox(height: 4),
          _person(
            context,
            audience.author,
            rootAuthor == audience.author
                ? 'author, started the thread'
                : 'author',
          ),
          if (!isReaction) ...[
            if (rootAuthor != null && rootAuthor != audience.author)
              _person(context, rootAuthor, 'started the thread'),
            for (final pubkey in tagged) _person(context, pubkey, 'tagged'),
          ],
          if (!isReaction && audience.isRootAuthorUnknown)
            _line(
              context,
              Icons.help_outline,
              const Text(
                'Thread started by somebody unknown: the post does not say '
                'who, and the first one is not loaded',
              ),
            ),
          if (!isReaction && leftOut.isNotEmpty)
            _line(
              context,
              Icons.person_off_outlined,
              CommaList(
                namesOf(leftOut, nameOf),
                lead: 'Left out, as a reply tags at most 32 people: ',
              ),
            ),
          if (audience.isGroupPost)
            _line(
              context,
              Icons.group_outlined,
              const Text(
                'Group post, but a response does not carry the group tag',
              ),
            ),
          if (!isReaction && relayHints.isNotEmpty)
            _line(
              context,
              Icons.tips_and_updates_outlined,
              CommaList(
                relayHints.map(shortRelay),
                lead: 'Tags also suggest ',
                trail: usesHints
                    ? ' (tried for people without a relay list)'
                    : ' (ignored, only declared inboxes are used)',
              ),
            ),
        ],
      ),
    );
  }

  Widget _person(BuildContext context, String pubkey, String role) {
    final inboxes = inboxesOf(pubkey);
    final hasNone = inboxes != null && inboxes.isEmpty;
    final name = pubkey == ownPubkey
        ? '${nameOf(pubkey)} (you)'
        : nameOf(pubkey);
    return _line(
      context,
      hasNone ? Icons.warning_amber : Icons.inbox_outlined,
      inboxes == null || hasNone
          ? Text(
              '$name · $role · '
              '${hasNone ? 'no inbox known' : 'relay list not loaded'}',
            )
          : CommaList(
              inboxes.map(shortRelay),
              lead: '$name · $role · ',
              trail: inboxes.length > NetworkSettings.maxInboxes
                  ? ' (up to ${NetworkSettings.maxInboxes} may be used)'
                  : '',
            ),
      isProblem: hasNone,
    );
  }

  Widget _line(
    BuildContext context,
    IconData icon,
    Widget text, {
    bool isProblem = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 16,
            color: isProblem ? scheme.error : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(child: text),
        ],
      ),
    );
  }
}

/// A remark in small letters.
class Explanation extends StatelessWidget {
  const Explanation(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class ErrorNotice extends StatelessWidget {
  const ErrorNotice(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
