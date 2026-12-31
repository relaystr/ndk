import 'package:material_ui/material_ui.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';

import '../network/network_settings.dart';
import 'gossip_demo.dart';
import 'reply_audience.dart';

String shortRelay(String url) =>
    url.replaceFirst(RegExp('^wss?://'), '').replaceFirst(RegExp(r'/$'), '');

String counted(int count, String one, String many) =>
    '$count ${count == 1 ? one : many}';

/// The names of [pubkeys], those only known by their npub last.
List<String> namesOf(
  Iterable<String> pubkeys,
  String Function(String pubkey) nameOf,
) {
  final names = pubkeys.map(nameOf).toList();
  bool isNpub(String name) => name.startsWith('npub1');
  return [...names.where((name) => !isNpub(name)), ...names.where(isNpub)];
}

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

/// The outboxes and inboxes somebody declared.
class RelayListView extends StatelessWidget {
  const RelayListView({
    super.key,
    required this.relayList,
    required this.nameOf,
  });

  final UserRelayList relayList;
  final String Function(String pubkey) nameOf;

  @override
  Widget build(BuildContext context) => GossipSection(
    title: 'Relays declared by ${nameOf(relayList.pubKey)}',
    children: [
      _row(context, 'Outboxes', 'they publish there', relayList.writeUrls),
      const SizedBox(height: 12),
      _row(context, 'Inboxes', 'they look for replies', relayList.readUrls),
    ],
  );

  Widget _row(
    BuildContext context,
    String name,
    String meaning,
    Iterable<String> urls,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$name, $meaning', style: Theme.of(context).textTheme.labelMedium),
      const SizedBox(height: 4),
      if (urls.isEmpty)
        const Text('None declared')
      else
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [for (final url in urls) _Tag(shortRelay(url))],
        ),
    ],
  );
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
            title: Text(counted(relays.length, 'relay', 'relays')),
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

/// A note with what can be done with it.
class GossipNote extends StatelessWidget {
  const GossipNote({
    super.key,
    required this.event,
    required this.nameOf,
    this.repostedBy,
    this.details,
    this.onReplies,
    this.onRespond,
  });

  final Nip01Event event;
  final String Function(String pubkey) nameOf;

  /// the name of who passed it on
  final String? repostedBy;

  /// what else to say about it
  final Widget? details;
  final VoidCallback? onReplies;
  final VoidCallback? onRespond;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 4),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (repostedBy case final name?) ...[
            _RepostedBy(name),
            const SizedBox(height: 8),
          ],
          PersonName(nameOf(event.pubKey), bold: true),
          const SizedBox(height: 4),
          Text(event.content, maxLines: 5, overflow: TextOverflow.ellipsis),
          if (details case final details?) ...[
            const Divider(height: 20),
            details,
          ],
          if (onReplies != null || onRespond != null)
            Wrap(
              spacing: 8,
              children: [
                if (onReplies != null)
                  TextButton.icon(
                    onPressed: onReplies,
                    icon: const Icon(Icons.forum_outlined),
                    label: const Text('Find replies'),
                  ),
                if (onRespond != null)
                  TextButton.icon(
                    onPressed: onRespond,
                    icon: const Icon(Icons.reply),
                    label: const Text('Respond'),
                  ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// Stands in for a reposted note that is not loaded.
class MissingRepost extends StatelessWidget {
  const MissingRepost({
    super.key,
    required this.repostedBy,
    required this.isLoading,
  });

  final String repostedBy;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 4),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RepostedBy(repostedBy),
          const SizedBox(height: 8),
          Text(isLoading ? 'Loading the post' : 'The post was not found'),
        ],
      ),
    ),
  );
}

class _RepostedBy extends StatelessWidget {
  const _RepostedBy(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(Icons.repeat, size: 16, color: color),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '$name reposted',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// Names the people a post tags.
class TaggedPeople extends StatelessWidget {
  const TaggedPeople(this.pubkeys, {super.key, required this.nameOf});

  final Iterable<String> pubkeys;
  final String Function(String pubkey) nameOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTextStyle.merge(
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      child: CommaList(namesOf(pubkeys, nameOf), lead: 'Tagged: '),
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
                  ? ' (${NetworkSettings.maxInboxes} of these are used)'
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

class PersonName extends StatelessWidget {
  const PersonName(this.name, {super.key, this.bold = false});

  final String name;
  final bool bold;

  @override
  Widget build(BuildContext context) => Text(
    name,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: bold ? const TextStyle(fontWeight: FontWeight.w600) : null,
  );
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

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: TextStyle(color: scheme.onSecondaryContainer)),
    );
  }
}
