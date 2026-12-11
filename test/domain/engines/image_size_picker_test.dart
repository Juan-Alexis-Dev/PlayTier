import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/image_size_picker.dart';

const spotifySizes = <ImageOption>[
  (url: 'https://img/640', width: 640),
  (url: 'https://img/300', width: 300),
  (url: 'https://img/64', width: 64),
];

void main() {
  test('takes the 300 px image for lists by default', () {
    expect(ImageSizePicker.pick(spotifySizes), 'https://img/300');
  });

  test('takes the smallest image at least as wide as the target', () {
    expect(ImageSizePicker.pick(spotifySizes, target: 301), 'https://img/640');
    expect(ImageSizePicker.pick(spotifySizes, target: 64), 'https://img/64');
    expect(ImageSizePicker.pick(spotifySizes, target: 10), 'https://img/64');
  });

  test('order of the input does not matter', () {
    expect(
      ImageSizePicker.pick(spotifySizes.reversed.toList()),
      'https://img/300',
    );
  });

  test('all smaller than the target: the largest', () {
    expect(ImageSizePicker.pick(spotifySizes, target: 1000), 'https://img/640');
  });

  test('no widths: the first image', () {
    expect(
      ImageSizePicker.pick([
        (url: 'https://img/a', width: null),
        (url: 'https://img/b', width: null),
      ]),
      'https://img/a',
    );
  });

  test('images without width are skipped when others have one', () {
    expect(
      ImageSizePicker.pick([
        (url: 'https://img/unknown', width: null),
        ...spotifySizes,
      ]),
      'https://img/300',
    );
  });

  test('no images: null', () {
    expect(ImageSizePicker.pick(const []), isNull);
  });
}
