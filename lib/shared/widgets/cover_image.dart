import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../cover_cache.dart';

/// Square cover from a URL, with a placeholder when missing or broken.
///
/// Covers are kept on disk ([CoverCache]), so a second launch does not
/// download them again, and decoded at the size shown (NFR-11): a 48 px
/// tile does not decode a 640 px image. A failed download shows the
/// placeholder and is tried again the next time the cover is built.
class CoverImage extends StatelessWidget {
  const CoverImage(
    this.url, {
    super.key,
    this.size = 48,
    this.borderRadius = 4,
    this.placeholderIcon = Icons.music_note,
  });

  final String? url;

  /// Side length. Use `double.infinity` to fill the parent.
  final double size;
  final double borderRadius;

  /// Icon shown while loading, without a URL or after an error.
  final IconData placeholderIcon;

  /// Short fade so covers do not pop in while scrolling.
  static const fadeIn = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Icon(
        placeholderIcon,
        // `size` may be infinite when the parent sets the size.
        size: size.isFinite ? size * 0.5 : 48,
        color: colorScheme.onSurfaceVariant,
      ),
    );
    final coverUrl = url;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox.square(
        dimension: size,
        child: coverUrl == null
            ? placeholder
            : LayoutBuilder(
                builder: (context, constraints) => CachedNetworkImage(
                  imageUrl: coverUrl,
                  cacheManager: CoverCache.instance,
                  fit: BoxFit.cover,
                  memCacheWidth: _decodeWidth(context, constraints),
                  fadeInDuration: fadeIn,
                  fadeOutDuration: fadeIn,
                  placeholder: (_, _) => placeholder,
                  errorWidget: (_, _, _) => placeholder,
                ),
              ),
      ),
    );
  }

  /// Width in physical pixels to decode the image at; null (full size)
  /// when the space is unknown.
  int? _decodeWidth(BuildContext context, BoxConstraints constraints) {
    final side = size.isFinite ? size : constraints.biggest.shortestSide;
    if (!side.isFinite || side <= 0) return null;
    return (side * MediaQuery.devicePixelRatioOf(context)).ceil();
  }
}
