import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/palette_validator.dart';
import 'package:playtier/domain/models/palette.dart';

Map<String, dynamic> file({
  Object? name = 'Emerald Night',
  Object? version = 1,
  Object? seed = '#12C66B',
  Object? overrides = const {
    'background': '#0E1210',
    'surface': '#17201B',
    'lyricsHighlight': '#7CFFB2',
  },
}) => {
  'name': ?name,
  'version': ?version,
  'seed': ?seed,
  'overrides': ?overrides,
};

List<String> errorsOf(Object? json) => PaletteValidator.validate(json).errors;

void main() {
  test('valid file with every override', () {
    final check = PaletteValidator.validate(file());
    expect(check.errors, isEmpty);
    expect(
      check.palette,
      const Palette(
        name: 'Emerald Night',
        seed: 0xFF12C66B,
        background: 0xFF0E1210,
        surface: 0xFF17201B,
        lyricsHighlight: 0xFF7CFFB2,
      ),
    );
  });

  test('only name and seed are required; name is trimmed', () {
    final check = PaletteValidator.validate(
      file(name: '  Night ', version: null, overrides: null),
    );
    expect(check.palette, const Palette(name: 'Night', seed: 0xFF12C66B));
  });

  test('lower-case hex is accepted', () {
    expect(
      PaletteValidator.validate(file(seed: '#12c66b')).palette?.seed,
      0xFF12C66B,
    );
  });

  test('not an object', () {
    expect(errorsOf([1, 2]), ['The file is not a palette.']);
    expect(errorsOf('text'), ['The file is not a palette.']);
  });

  test('missing or empty name', () {
    expect(errorsOf(file(name: null)), contains('"name" is required.'));
    expect(errorsOf(file(name: '   ')), contains('"name" is required.'));
    expect(errorsOf(file(name: 3)), contains('"name" is required.'));
  });

  test('name too long', () {
    expect(
      errorsOf(file(name: 'x' * (PaletteValidator.maxNameLength + 1))),
      contains(contains('longer than')),
    );
  });

  test('missing seed', () {
    final check = PaletteValidator.validate(file(seed: null));
    expect(check.palette, isNull);
    expect(check.errors, contains('"seed" is required.'));
  });

  test('invalid colors', () {
    for (final bad in ['12C66B', '#12C66', '#12C66BFF', '#GGGGGG', 42]) {
      expect(
        errorsOf(file(seed: bad)),
        contains('"seed" must be a color like "#12C66B".'),
        reason: '$bad',
      );
    }
    expect(
      errorsOf(file(overrides: {'surface': 'red'})),
      contains('"surface" must be a color like "#12C66B".'),
    );
  });

  test('unsupported version', () {
    expect(errorsOf(file(version: 2)), contains(contains('version')));
  });

  test('unknown override and non-object overrides', () {
    expect(
      errorsOf(file(overrides: {'primary': '#FFFFFF'})),
      contains('Unknown override "primary".'),
    );
    expect(
      errorsOf(file(overrides: ['#000000'])),
      contains('"overrides" must be an object.'),
    );
  });

  test('light background or surface is refused (dark mode only)', () {
    expect(
      errorsOf(file(overrides: {'background': '#FFFFFF'})),
      contains(contains('"background" is too light')),
    );
    expect(
      errorsOf(file(overrides: {'surface': '#9A9A9A'})),
      contains(contains('"surface" is too light')),
    );
  });

  test('highlight too close to the background is refused', () {
    expect(
      errorsOf(
        file(
          overrides: {'background': '#101010', 'lyricsHighlight': '#202020'},
        ),
      ),
      contains('"lyricsHighlight" is too close to the background.'),
    );
  });

  test('highlight without background is checked on the default one', () {
    expect(
      errorsOf(file(overrides: {'lyricsHighlight': '#1A1A1A'})),
      contains('"lyricsHighlight" is too close to the background.'),
    );
    expect(errorsOf(file(overrides: {'lyricsHighlight': '#7CFFB2'})), isEmpty);
  });

  test('reports every problem at once', () {
    expect(errorsOf({'version': 9, 'seed': 'x'}).length, 3);
  });

  group('encode', () {
    test('writes the file format and round-trips', () {
      const palette = Palette(
        name: 'Emerald Night',
        seed: 0xFF12C66B,
        background: 0xFF0E1210,
        lyricsHighlight: 0xFF7CFFB2,
      );
      final json = PaletteValidator.encode(palette);

      expect(json, {
        'name': 'Emerald Night',
        'version': 1,
        'seed': '#12C66B',
        'overrides': {'background': '#0E1210', 'lyricsHighlight': '#7CFFB2'},
      });
      expect(PaletteValidator.validate(json).palette, palette);
    });

    test('no overrides key when there are none', () {
      expect(
        PaletteValidator.encode(const Palette(name: 'G', seed: 0xFF000A01)),
        {'name': 'G', 'version': 1, 'seed': '#000A01'},
      );
    });
  });

  test('contrast: black on white is 21, a color with itself is 1', () {
    expect(
      PaletteValidator.contrast(0xFF000000, 0xFFFFFFFF),
      closeTo(21, 0.01),
    );
    expect(PaletteValidator.contrast(0xFF12C66B, 0xFF12C66B), 1);
  });
}
