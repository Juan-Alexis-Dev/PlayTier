/// One image of a Spotify `images` array. [width] is null when Spotify
/// does not say it (e.g. some playlist covers).
typedef ImageOption = ({String url, int? width});

/// Picks which Spotify image to download (NFR-11). Pure Dart, no I/O.
///
/// Spotify sends each cover in several sizes (usually 640, 300 and 64
/// px, largest first). Track lists only need a small one, so downloading
/// the largest wastes data and decoding time, mostly on Android.
abstract final class ImageSizePicker {
  /// Side in px used for track lists, mosaics and small covers.
  static const listSize = 300;

  /// URL of the smallest image at least [target] px wide.
  ///
  /// - Every image is smaller than [target]: the largest one.
  /// - No image has a width: the first one (Spotify lists them largest
  ///   first).
  /// - No images: null.
  static String? pick(List<ImageOption> images, {int target = listSize}) {
    if (images.isEmpty) return null;

    final known = [
      for (final image in images)
        if (image.width != null) image,
    ]..sort((a, b) => a.width!.compareTo(b.width!));
    if (known.isEmpty) return images.first.url;

    for (final image in known) {
      if (image.width! >= target) return image.url;
    }
    return known.last.url;
  }
}
