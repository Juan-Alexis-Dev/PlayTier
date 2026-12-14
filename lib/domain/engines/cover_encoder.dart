import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Turns a JPEG or PNG image into a playlist cover Spotify accepts: a
/// square JPEG, base64-encoded, of at most [maxBase64Length] characters.
///
/// Crops the center square, shrinks it to [size] px and lowers the JPEG
/// quality until it fits. Transparent PNG areas are drawn on black (JPEG
/// has no transparency).
abstract final class CoverEncoder {
  /// Spotify's limit for `PUT /playlists/{id}/images`.
  static const maxBase64Length = 256 * 1024;

  /// Side of the cover in pixels (Spotify shows covers at 640 px max).
  static const size = 640;

  static const _qualities = [90, 80, 70, 60, 50, 40, 30];

  /// Throws [FormatException] if [bytes] is not a JPEG or PNG image.
  static String encode(Uint8List bytes) {
    final format = img.findFormatForData(bytes);
    if (format != img.ImageFormat.jpg && format != img.ImageFormat.png) {
      throw const FormatException('The image must be a JPEG or PNG file.');
    }
    final read = img.decodeImage(bytes);
    if (read == null) {
      throw const FormatException('The image could not be read.');
    }
    // Phone photos are often stored sideways with an EXIF rotation.
    final decoded = img.bakeOrientation(read);

    final side = min(decoded.width, decoded.height);
    var square = img.copyCrop(
      decoded,
      x: (decoded.width - side) ~/ 2,
      y: (decoded.height - side) ~/ 2,
      width: side,
      height: side,
    );
    if (side > size) {
      square = img.copyResize(
        square,
        width: size,
        height: size,
        interpolation: img.Interpolation.average,
      );
    }

    for (final quality in _qualities) {
      final encoded = base64Encode(img.encodeJpg(square, quality: quality));
      if (encoded.length <= maxBase64Length) return encoded;
    }
    throw const FormatException('The image is too large for a cover.');
  }
}
