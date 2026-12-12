import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/app/theme/app_colors.dart';
import 'package:playtier/app/theme/app_theme.dart';
import 'package:playtier/app/theme/preset_palettes.dart';
import 'package:playtier/domain/engines/palette_validator.dart';
import 'package:playtier/domain/models/palette.dart';

/// WCAG contrast of the color pairs the app draws text and icons with, in
/// every preset palette, in dark and light mode (v1.0 accessibility,
/// FR-15.1), and in an imported palette that just passes
/// `PaletteValidator`.
void main() {
  double contrast(Color a, Color b) =>
      PaletteValidator.contrast(a.toARGB32(), b.toARGB32());

  const text = PaletteValidator.minTextContrast; // 4.5
  const icons = PaletteValidator.minHighlightContrast; // 3.0

  /// (what, foreground, background, minimum)
  List<(String, Color, Color, double)> pairs(ThemeData theme) {
    final c = theme.colorScheme;
    final page = theme.scaffoldBackgroundColor;
    return [
      ('text on page', c.onSurface, page, text),
      ('secondary text on page', c.onSurfaceVariant, page, text),
      ('text on surface', c.onSurface, c.surface, text),
      ('secondary text on surface', c.onSurfaceVariant, c.surface, text),
      (
        'secondary text on mini-player',
        c.onSurfaceVariant,
        c.surfaceContainerHigh,
        text,
      ),
      ('level badge (primary) on page', c.primary, page, text),
      ('error text on page', c.error, page, text),
      ('Play button text', c.onPrimary, c.primary, text),
      (
        'Shuffle / Retry button text',
        c.onSecondaryContainer,
        c.secondaryContainer,
        text,
      ),
      ('stars and icons (primary) on surface', c.primary, c.surface, icons),
    ];
  }

  void expectReadable(Palette palette, {bool light = false}) {
    final theme = light ? AppTheme.light(palette) : AppTheme.dark(palette);
    final mode = light ? 'light' : 'dark';
    for (final (what, foreground, background, minimum) in pairs(theme)) {
      expect(
        contrast(foreground, background),
        greaterThanOrEqualTo(minimum),
        reason: '${palette.name} ($mode): $what',
      );
    }
    expect(
      contrast(
        theme.extension<AppColors>()!.lyricsHighlight,
        theme.scaffoldBackgroundColor,
      ),
      greaterThanOrEqualTo(icons),
      reason: '${palette.name} ($mode): lyrics highlight on page',
    );
  }

  group('preset palettes, dark', () {
    for (final palette in PresetPalettes.all) {
      test(palette.name, () => expectReadable(palette));
    }
  });

  group('preset palettes, light', () {
    for (final palette in PresetPalettes.all) {
      test(palette.name, () => expectReadable(palette, light: true));
    }
  });

  test('light mode ignores the dark overrides', () {
    const palette = Palette(
      name: 'Overrides',
      seed: 0xFF12C66B,
      background: 0xFF0E1210,
      surface: 0xFF17201B,
      lyricsHighlight: 0xFF7CFFB2,
    );
    final light = AppTheme.light(palette);

    expect(light.brightness, Brightness.light);
    expect(light.scaffoldBackgroundColor, light.colorScheme.surface);
    expect(
      light.extension<AppColors>()!.lyricsHighlight,
      light.colorScheme.primary,
    );
    expect(AppTheme.dark(palette).scaffoldBackgroundColor, Color(0xFF0E1210));
  });

  // Imported palettes are only checked for dark mode; light mode comes
  // from the seed alone, so any seed must give a readable light theme.
  group('any seed is readable in light mode', () {
    const seeds = {
      'yellow': 0xFFFFFF00,
      'cyan': 0xFF00FFFF,
      'red': 0xFFFF0000,
      'white': 0xFFFFFFFF,
      'black': 0xFF000000,
      'grey': 0xFF808080,
    };
    for (final MapEntry(key: name, value: seed) in seeds.entries) {
      test(
        name,
        () => expectReadable(Palette(name: name, seed: seed), light: true),
      );
    }
  });

  test('an imported palette at the validator limit stays readable', () {
    final check = PaletteValidator.validate({
      'name': 'Grey limit',
      'seed': '#2F7BFF',
      'overrides': {'background': '#444444', 'surface': '#444444'},
    });
    expect(check.errors, isEmpty);
    expectReadable(check.palette!);
  });

  test('a background that dims the secondary text is refused', () {
    // White-ish text passes on #555555 (5.8), secondary text does not (4.4).
    expect(
      PaletteValidator.validate({
        'name': 'Too light',
        'seed': '#2F7BFF',
        'overrides': {'background': '#555555'},
      }).errors,
      contains('"background" is too light: text would be hard to read.'),
    );
  });
}
