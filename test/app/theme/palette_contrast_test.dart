import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/app/theme/app_theme.dart';
import 'package:playtier/app/theme/preset_palettes.dart';
import 'package:playtier/domain/engines/palette_validator.dart';
import 'package:playtier/domain/models/palette.dart';

/// WCAG contrast of the color pairs the app draws text and icons with, in
/// every preset palette (v1.0 accessibility) and in an imported palette
/// that just passes `PaletteValidator`.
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

  void expectReadable(Palette palette) {
    final theme = AppTheme.fromPalette(palette);
    for (final (what, foreground, background, minimum) in pairs(theme)) {
      expect(
        contrast(foreground, background),
        greaterThanOrEqualTo(minimum),
        reason: '${palette.name}: $what',
      );
    }
  }

  group('preset palettes', () {
    for (final palette in PresetPalettes.all) {
      test(palette.name, () => expectReadable(palette));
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
