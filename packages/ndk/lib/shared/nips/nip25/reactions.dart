import 'package:ndk_core/domain_layer/entities/nip_01_event.dart';
import 'package:ndk_core/shared/helpers/relay_helper.dart';
import 'package:ndk_core/shared/nips/nip01/event_kind_classification.dart';

class Reaction {
  static const int kKind = 7;

  /// Builds the NIP-25 tags of a reaction to [target].
  ///
  /// [relayHint] is a relay where [target] can be found. An invalid URL is
  /// treated as no hint.
  static List<List<String>> tagsFor(Nip01Event target, {String? relayHint}) {
    final hint = relayHint == null ? null : cleanRelayUrl(relayHint);
    final isAddressable = EventKindClassification.isAddressableKind(
      target.kind,
    );

    return [
      ["e", target.id, hint ?? "", target.pubKey],
      if (isAddressable)
        [
          "a",
          "${target.kind}:${target.pubKey}:${target.getDtag() ?? ''}",
          hint ?? "",
          target.pubKey,
        ],
      ["p", target.pubKey, ?hint],
      ["k", target.kind.toString()],
    ];
  }
}
