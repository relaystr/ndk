import 'package:material_ui/material_ui.dart';
import 'package:ndk/entities.dart';
import 'package:ndk_flutter/ndk_flutter.dart';

import '../profile_page.dart';
import 'post_content.dart';

/// [pubkeys] with those only known by their npub last.
List<String> namedFirst(
  Iterable<String> pubkeys,
  String Function(String pubkey) nameOf,
) {
  bool isNamed(String pubkey) => !nameOf(pubkey).startsWith('npub1');
  return [
    ...pubkeys.where(isNamed),
    ...pubkeys.where((pubkey) => !isNamed(pubkey)),
  ];
}

/// What is known about the people shown.
class GossipPeople {
  const GossipPeople({
    required this.ndkFlutter,
    required this.nameOf,
    required this.profileOf,
  });

  final NdkFlutter ndkFlutter;
  final String Function(String pubkey) nameOf;
  final Metadata? Function(String pubkey) profileOf;

  /// Shows the profile of [pubkey] above the current page.
  Future<void> open(BuildContext context, String pubkey) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (context) => ProfilePage(
          ndkFlutter: ndkFlutter,
          getLoggedPubkey: () => ndkFlutter.ndk.accounts.getPublicKey(),
          initialPubkey: pubkey,
          showLogoutButton: false,
        ),
      );
}

/// The picture and name of somebody. Opens their profile when tapped.
class PersonLink extends StatelessWidget {
  const PersonLink(
    this.pubkey, {
    super.key,
    required this.people,
    this.radius = 10,
    this.isBold = false,
  });

  final String pubkey;
  final GossipPeople people;
  final double radius;
  final bool isBold;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(radius + 4),
    onTap: () => people.open(context, pubkey),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 6, 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NPicture(
            ndkFlutter: people.ndkFlutter,
            metadata: _pictured(),
            circleAvatarRadius: radius,
          ),
          const SizedBox(width: 6),
          Flexible(child: PersonName(people.nameOf(pubkey), bold: isBold)),
        ],
      ),
    ),
  );

  /// What the picture is made from. Never null, as [NPicture] would load the
  /// profile again on each build.
  Metadata _pictured() {
    final profile = people.profileOf(pubkey);
    final picture = profile?.picture;
    return Metadata(
      pubKey: pubkey,
      name: profile?.name,
      displayName: profile?.displayName,
      picture: picture != null && isRemoteLink(picture) ? picture : null,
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

/// The people a post tags. Of many only the first are shown until asked for.
class TaggedPeople extends StatefulWidget {
  const TaggedPeople(
    this.pubkeys, {
    super.key,
    required this.people,
    this.limit = 8,
  });

  final Iterable<String> pubkeys;
  final GossipPeople people;
  final int limit;

  @override
  State<TaggedPeople> createState() => _TaggedPeopleState();
}

class _TaggedPeopleState extends State<TaggedPeople> {
  bool _showsAll = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pubkeys = namedFirst(widget.pubkeys, widget.people.nameOf);
    final isLong = pubkeys.length > widget.limit + 1;
    final shown = isLong && !_showsAll ? pubkeys.take(widget.limit) : pubkeys;
    return DefaultTextStyle.merge(
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
      child: Wrap(
        spacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Tagged:'),
          for (final pubkey in shown)
            PersonLink(pubkey, key: ValueKey(pubkey), people: widget.people),
          if (isLong)
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                textStyle: theme.textTheme.bodySmall,
              ),
              onPressed: () => setState(() => _showsAll = !_showsAll),
              child: Text(
                _showsAll
                    ? 'Show less'
                    : 'and ${pubkeys.length - shown.length} more',
              ),
            ),
        ],
      ),
    );
  }
}
