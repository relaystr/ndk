import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

import '../../helpers/relay_hint.dart';

class Reaction {
  static const int kKind = 7;

  /// Longest `d` tag copied from a target into a reaction.
  static const int kMaxDTagLength = 1024;

  /// Builds the NIP-25 tags of a reaction to [target].
  ///
  /// [relayHint] is a relay where [target] can be found. A URL rejected by
  /// [publicRelayHint] is treated as no hint.
  ///
  /// The coordinate of an addressable [target] is left out when its `d` tag is
  /// longer than [kMaxDTagLength].
  static List<List<String>> tagsFor(Nip01Event target, {String? relayHint}) {
    final hint = publicRelayHint(relayHint);
    final dTag = target.getDtag() ?? "";
    final hasCoordinate =
        EventKindClassification.isAddressableKind(target.kind) &&
        dTag.length <= kMaxDTagLength;

    return [
      ["e", target.id, hint ?? "", target.pubKey],
      if (hasCoordinate)
        [
          "a",
          "${target.kind}:${target.pubKey}:$dTag",
          hint ?? "",
          target.pubKey,
        ],
      ["p", target.pubKey, ?hint],
      ["k", target.kind.toString()],
    ];
  }
}
