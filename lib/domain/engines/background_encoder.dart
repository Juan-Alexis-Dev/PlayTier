import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Turns a JPEG or PNG image into the app background: a base64 JPEG whose
/// longest side is at most [maxSide] px, upright (EXIF rotation applied).
/// Small enough to keep in the settings table and decode at startup.
abstract final class BackgroundEncoder {
  /// Enough for a phone or a desktop window; the image fills the screen.
  static const maxSide = 1600;

  static const quality = 80;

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
    var image = img.bakeOrientation(read);
    final longest = max(image.width, image.height);
    if (longest > maxSide) {
      image = image.width >= image.height
          ? img.copyResize(image, width: maxSide)
          : img.copyResize(image, height: maxSide);
    }
    return base64Encode(img.encodeJpg(image, quality: quality));
  }
}
