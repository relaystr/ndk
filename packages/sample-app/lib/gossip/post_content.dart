import 'package:material_ui/material_ui.dart';
import 'package:ndk/domain_layer/usecases/gossip/local_relay.dart';

final _link = RegExp(
  r'https://[^\s<>"]*[^\s<>".,;:!?)\]]',
  caseSensitive: false,
);
final _blankLines = RegExp(r'\n\s*\n');
final _imagePath = RegExp(r'\.(jpe?g|png|gif|webp)$', caseSensitive: false);

/// The links to images in [text], each once, that are not on this device or in
/// its network.
List<String> imagesIn(String text) => {
  for (final match in _link.allMatches(text))
    if (match[0]! case final url when _isImage(url)) url,
}.toList();

bool _isImage(String url) =>
    isRemoteLink(url) && _imagePath.hasMatch(Uri.parse(url).path);

/// Whether [url] is a secure link that does not lead to this device or its
/// network.
bool isRemoteLink(String url) {
  final uri = Uri.tryParse(url);
  return uri != null &&
      uri.isScheme('https') &&
      uri.host.isNotEmpty &&
      !isLocalRelayUrl(url);
}

/// The text of a post with the first of its images below.
///
/// Images get a place of fixed height, so that nothing moves once they load.
class PostContent extends StatelessWidget {
  const PostContent(this.text, {super.key, this.isWhole = false});

  static const maxImages = 4;
  static const imageHeight = 240.0;
  static const _smallImageHeight = 140.0;
  static const _gap = 8.0;

  final String text;

  /// whether to show all of the text, however long it is
  final bool isWhole;

  @override
  Widget build(BuildContext context) {
    final images = imagesIn(text).take(maxImages).toList();
    final rest = text
        .replaceAllMapped(
          _link,
          (match) => images.contains(match[0]) ? '' : match[0]!,
        )
        .replaceAll(_blankLines, '\n\n')
        .trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (rest.isNotEmpty)
          Text(
            rest,
            maxLines: isWhole ? null : 5,
            overflow: isWhole ? null : TextOverflow.ellipsis,
          ),
        if (images.length == 1)
          _row([_PostImage(images.single)], imageHeight)
        else
          for (var i = 0; i < images.length; i += 2)
            _row([
              for (final url in images.skip(i).take(2)) _PostImage(url),
            ], _smallImageHeight),
      ],
    );
  }

  Widget _row(List<Widget> images, double height) => Padding(
    padding: const EdgeInsets.only(top: _gap),
    child: SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [for (final image in images) Expanded(child: image)],
      ),
    ),
  );
}

class _PostImage extends StatelessWidget {
  const _PostImage(this.url);

  /// longest side images are decoded to, however large they are
  static const _maxPixels = 1200;

  final String url;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: scheme.surfaceContainerHighest,
        child: Image(
          image: ResizeImage(
            NetworkImage(url),
            width: _maxPixels,
            height: _maxPixels,
            policy: ResizeImagePolicy.fit,
          ),
          fit: BoxFit.contain,
          semanticLabel: 'Image in the post',
          errorBuilder: (context, _, _) => Tooltip(
            message: url,
            child: Center(
              child: Icon(
                Icons.broken_image_outlined,
                color: scheme.onSurfaceVariant,
                semanticLabel: 'Image not available',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
