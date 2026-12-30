import 'package:material_ui/material_ui.dart';
import 'package:ndk/entities.dart';
import 'package:ndk/ndk.dart';

import 'gossip_demo.dart';
import 'reply_audience.dart';

String shortRelay(String url) =>
    url.replaceFirst(RegExp('^wss?://'), '').replaceFirst(RegExp(r'/$'), '');

String counted(int count, String one, String many) =>
    '$count ${count == 1 ? one : many}';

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

/// Which relays a request was sent to, for whom, and how they answered.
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
        counted(relays.length, 'relay', 'relays'),
        if (people > 0)
          'answers for ${result.answeredPeople.length} of '
              '${counted(people, 'person', 'people')}',
        if (result.withoutRelayList > 0)
          '${result.withoutRelayList} without a relay list',
        counted(result.events.length, 'post', 'posts'),
        if (took != null)
          '${(took.inMilliseconds / 1000).toStringAsFixed(1)} s'
        else
          'loading',
      ].join(' · '),
      children: [
        if (!result.isDone) const LinearProgressIndicator(),
        if (result.error case final error?) ErrorNotice('$error'),
        for (final MapEntry(key: url, value: users) in relays)
          _relay(context, url, users),
      ],
    );
  }

  Widget _relay(BuildContext context, String url, Set<String> users) {
    final outcome = result.outcomes[url];
    final (icon, color, label) = _requestStatus(context, outcome);
    final details = [
      if (users.isNotEmpty) counted(users.length, 'person', 'people'),
      if (result.replacements.contains(url)) 'took over for a failed relay',
      if (bootstrapRelays.any((relay) => shortRelay(relay) == shortRelay(url)))
        'bootstrap relay',
      label,
      if (outcome?.message case final message? when message.isNotEmpty) message,
    ].join(' · ');
    return ExpansionTile(
      key: PageStorageKey(url),
      dense: true,
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      leading: Icon(icon, color: color, semanticLabel: label),
      title: Text(shortRelay(url)),
      subtitle: Text(details, maxLines: 2, overflow: TextOverflow.ellipsis),
      enabled: users.isNotEmpty,
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.only(left: 40, bottom: 12),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final pubkey in users.take(30)) PersonName(nameOf(pubkey)),
            if (users.length > 30) Text('and ${users.length - 30} more'),
          ],
        ),
      ],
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
    final recipients = delivery.recipients;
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
          coverage: delivery.publication,
          isPreview: isPreview,
        ),
        for (final MapEntry(key: pubkey, value: coverage) in recipients.entries)
          _Coverage(
            icon: Icons.inbox,
            who: Row(
              children: [
                const Text('Inboxes of '),
                Flexible(child: PersonName(nameOf(pubkey))),
              ],
            ),
            coverage: coverage,
            isPreview: isPreview,
            missing: delivery.leftOutRecipients.contains(pubkey)
                ? 'left out, too many recipients or relays'
                : _suggestedFor(pubkey) == 0
                ? 'no relay list found'
                : 'no relay list found, trying '
                      '${counted(_suggestedFor(pubkey), 'relay', 'relays')} '
                      'that tags suggest',
          ),
        if (recipients.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Nobody else is notified.'),
          ),
        if (delivery.unresolvedReferences.isNotEmpty)
          Text(
            'The author of '
            '${counted(delivery.unresolvedReferences.length, 'event', 'events')} '
            'it refers to is unknown.',
          ),
        const Divider(height: 24),
        for (final target in delivery.targets) _target(context, target),
      ],
    );
  }

  int _suggestedFor(String pubkey) => delivery.targets
      .where(
        (delivery) => delivery.target.reasons.contains(
          BroadcastTargetReason(
            BroadcastTargetRole.inferredInbox,
            pubkey: pubkey,
          ),
        ),
      )
      .length;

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
    final inboxes = reasons
        .where((reason) => reason.role == BroadcastTargetRole.inbox)
        .length;
    final roles = [
      if (reasons.any((reason) => reason.role == BroadcastTargetRole.outbox))
        'your outbox',
      if (inboxes > 0) 'inbox of ${counted(inboxes, 'person', 'people')}',
      if (reasons.any(
        (reason) => reason.role == BroadcastTargetRole.inferredInbox,
      ))
        'suggested by a tag',
      if (reasons.any(
        (reason) => reason.role == BroadcastTargetRole.configured,
      ))
        'bootstrap relay',
      if (!isPreview) label,
      if (outcome?.message case final message? when message.isNotEmpty) message,
    ];
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color, semanticLabel: label),
      title: Text(shortRelay(target.target.relayUrl)),
      subtitle: Text(
        roles.join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _Coverage extends StatelessWidget {
  const _Coverage({
    required this.icon,
    required this.who,
    required this.coverage,
    required this.isPreview,
    this.missing = 'none',
  });

  final IconData icon;
  final Widget who;
  final BroadcastCoverage coverage;
  final bool isPreview;
  final String missing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final failed =
        coverage.targets == 0 ||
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
      subtitle: Text(
        coverage.targets == 0
            ? missing
            : isPreview
            ? counted(coverage.targets, 'relay', 'relays')
            : 'accepted by ${coverage.accepted} of '
                  '${counted(coverage.targets, 'relay', 'relays')}',
      ),
    );
  }
}

/// A note with what can be done with it.
class GossipNote extends StatelessWidget {
  const GossipNote({
    super.key,
    required this.event,
    required this.demo,
    this.maxTagged,
    this.onReplies,
    this.onRespond,
  });

  final Nip01Event event;
  final GossipDemo demo;

  /// how many people to name, null for all
  final int? maxTagged;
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
          PersonName(demo.nameOf(event.pubKey), bold: true),
          const SizedBox(height: 4),
          Text(event.content, maxLines: 5, overflow: TextOverflow.ellipsis),
          const Divider(height: 20),
          ReplyAudienceView(
            audience: demo.audienceOf(event),
            nameOf: demo.nameOf,
            inboxCountOf: demo.inboxCountOf,
            usesHints: demo.useSuggestedRelays,
            ownPubkey: demo.account?.pubkey,
            maxTagged: maxTagged,
          ),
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

/// Who gets a response in their inboxes, and what else decides on its relays.
class ReplyAudienceView extends StatelessWidget {
  const ReplyAudienceView({
    super.key,
    required this.audience,
    required this.nameOf,
    required this.inboxCountOf,
    this.usesHints = false,
    this.ownPubkey,
    this.maxTagged,
  });

  final ReplyAudience audience;
  final String Function(String pubkey) nameOf;
  final int? Function(String pubkey) inboxCountOf;
  final bool usesHints;
  final String? ownPubkey;
  final int? maxTagged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ReplyAudience(:rootAuthor, :tagged, :leftOut, :relayHints) = audience;
    final named = tagged.take(maxTagged ?? tagged.length);
    final unnamed = tagged.length - named.length;
    return DefaultTextStyle.merge(
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            audience.canReply
                ? 'A reply reaches the inboxes of'
                : 'A reaction reaches the inboxes of',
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
          if (rootAuthor != null && rootAuthor != audience.author)
            _person(context, rootAuthor, 'started the thread'),
          for (final pubkey in named) _person(context, pubkey, 'tagged'),
          if (unnamed > 0) _line(context, Icons.more_horiz, '$unnamed more'),
          if (audience.isRootAuthorUnknown)
            _line(
              context,
              Icons.help_outline,
              'Thread started by somebody unknown: the post does not say who, '
              'and the first one is not loaded',
            ),
          if (leftOut > 0)
            _line(
              context,
              Icons.person_off_outlined,
              '${counted(leftOut, 'tagged person', 'tagged people')} left out, '
              'a reply tags at most 32',
            ),
          if (audience.isGroupPost)
            _line(
              context,
              Icons.group_outlined,
              'Group post, but a response does not carry the group tag',
            ),
          if (relayHints.isNotEmpty)
            _line(
              context,
              Icons.tips_and_updates_outlined,
              'Tags also suggest ${relayHints.map(shortRelay).join(', ')} '
              '${usesHints ? '(tried for people without a relay list)' : '(ignored, only declared inboxes are used)'}',
            ),
        ],
      ),
    );
  }

  Widget _person(BuildContext context, String pubkey, String role) {
    final inboxes = inboxCountOf(pubkey);
    return _line(
      context,
      inboxes == 0 ? Icons.warning_amber : Icons.inbox_outlined,
      [
        pubkey == ownPubkey ? '${nameOf(pubkey)} (you)' : nameOf(pubkey),
        role,
        switch (inboxes) {
          null => 'relay list not loaded',
          0 => 'no inbox known',
          final count when count > GossipDemo.maxInboxes =>
            '${GossipDemo.maxInboxes} of $count inboxes',
          final count => counted(count, 'inbox', 'inboxes'),
        },
      ].join(' · '),
      isProblem: inboxes == 0,
    );
  }

  Widget _line(
    BuildContext context,
    IconData icon,
    String text, {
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
          Expanded(
            child: Text(text, maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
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
