import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:playtier/domain/engines/background_encoder.dart';

Uint8List png(int width, int height) =>
    img.encodePng(img.Image(width: width, height: height));

img.Image decode(String base64) => img.decodeJpg(base64Decode(base64))!;

/// The app background: a JPEG no larger than needed.
void main() {
  test('a large image is shrunk, keeping its shape', () {
    final out = decode(BackgroundEncoder.encode(png(3200, 1600)));

    expect(out.width, BackgroundEncoder.maxSide);
    expect(out.height, BackgroundEncoder.maxSide ~/ 2);
  });

  test('a tall image is shrunk by its height', () {
    final out = decode(BackgroundEncoder.encode(png(1000, 2000)));

    expect(out.height, BackgroundEncoder.maxSide);
    expect(out.width, 800);
  });

  test('a small image keeps its size', () {
    final out = decode(BackgroundEncoder.encode(png(400, 300)));

    expect((out.width, out.height), (400, 300));
  });

  test('anything else is refused', () {
    expect(
      () => BackgroundEncoder.encode(Uint8List.fromList(utf8.encode('hi'))),
      throwsFormatException,
    );
  });
}
