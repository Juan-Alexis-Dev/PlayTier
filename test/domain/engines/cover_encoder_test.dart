import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:playtier/domain/engines/cover_encoder.dart';

/// Image of [width]×[height]; [noise] makes it hard to compress.
img.Image picture(int width, int height, {bool noise = false}) {
  final random = Random(1);
  final image = img.Image(width: width, height: height);
  for (final pixel in image) {
    if (noise) {
      pixel.setRgb(
        random.nextInt(256),
        random.nextInt(256),
        random.nextInt(256),
      );
    } else {
      pixel.setRgb(pixel.x * 255 ~/ width, 120, pixel.y * 255 ~/ height);
    }
  }
  return image;
}

img.Image decodeCover(String cover) {
  final bytes = base64Decode(cover);
  expect(img.findFormatForData(bytes), img.ImageFormat.jpg);
  return img.decodeJpg(bytes)!;
}

void main() {
  test('a wide PNG becomes a centered 640 px square JPEG', () {
    final png = img.encodePng(picture(1200, 800));

    final cover = decodeCover(CoverEncoder.encode(png));

    expect((cover.width, cover.height), (640, 640));
  });

  test('a JPEG is accepted too', () {
    final jpg = img.encodeJpg(picture(800, 1000));
    final cover = decodeCover(CoverEncoder.encode(jpg));
    expect((cover.width, cover.height), (640, 640));
  });

  test('small images keep their size (only cropped)', () {
    final png = img.encodePng(picture(300, 200));
    final cover = decodeCover(CoverEncoder.encode(png));
    expect((cover.width, cover.height), (200, 200));
  });

  test('a hard to compress image still fits in 256 KB', () {
    final png = img.encodePng(picture(2000, 2000, noise: true));

    final cover = CoverEncoder.encode(png);

    expect(cover.length, lessThanOrEqualTo(CoverEncoder.maxBase64Length));
    decodeCover(cover);
  });

  test('other formats and random bytes are refused', () {
    final gif = img.encodeGif(picture(50, 50));
    expect(() => CoverEncoder.encode(gif), throwsFormatException);
    expect(
      () => CoverEncoder.encode(Uint8List.fromList([1, 2, 3, 4, 5])),
      throwsFormatException,
    );
  });

  test('the default cover asset is a valid cover', () {
    // The file declared in pubspec.yaml (assets/images/playback_cover.png).
    final bytes = File('assets/images/playback_cover.png').readAsBytesSync();
    final cover = CoverEncoder.encode(bytes);
    expect(cover.length, lessThanOrEqualTo(CoverEncoder.maxBase64Length));
  });
}
