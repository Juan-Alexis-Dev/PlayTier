import 'dart:math' as math;

import '../models/palette.dart';

/// Result of checking a palette file: the palette, or why it was refused.
typedef PaletteCheck = ({Palette? palette, List<String> errors});

/// Reads, validates and writes the palette file format (FR-15.4, FR-15.5).
/// Pure Dart, no I/O.
///
/// ```json
/// {
///   "name": "Emerald Night",
///   "version": 1,
///   "seed": "#12C66B",
///   "overrides": {
///     "background": "#0E1210",
///     "surface": "#17201B",
///     "lyricsHighlight": "#7CFFB2"
///   }
/// }
/// ```
///
/// Rules: `name` (1–[maxNameLength] chars) and `seed` are required;
/// `version` is optional but must be [version]; colors are `#RRGGBB`;
/// only the three overrides above are allowed. Contrast (WCAG): text on
/// `background`/`surface` at least [minTextContrast], checked with the
/// dimmer secondary text ([secondaryTextColor]) so every text passes (this
/// also keeps them dark, FR-15.1), and `lyricsHighlight` on the background
/// at least [minHighlightContrast]. Overrides apply to dark mode only;
/// light mode is generated from the seed, which is readable with any seed
/// (checked in `palette_contrast_test.dart`).
abstract final class PaletteValidator {
  static const version = 1;
  static const maxNameLength = 40;
  static const minTextContrast = 4.5;
  static const minHighlightContrast = 3.0;

  /// Light text color of Material 3 dark schemes (≈ `onSurface`).
  static const textColor = 0xFFE6E1E5;

  /// Dimmer text of Material 3 dark schemes (≈ `onSurfaceVariant`):
  /// subtitles, artist names, empty states. Darker than [textColor], so a
  /// background that passes with it passes with both.
  static const secondaryTextColor = 0xFFCAC4D0;

  /// Background used for the highlight check when the file has none
  /// (≈ Material 3 dark `surface`).
  static const defaultBackground = 0xFF141218;

  static const _overrideKeys = {'background', 'surface', 'lyricsHighlight'};
  static final _hex = RegExp(r'^#[0-9a-fA-F]{6}$');

  /// Checks decoded JSON ([json] from `jsonDecode`). Returns the palette
  /// when valid, otherwise every problem found (English, for the UI).
  static PaletteCheck validate(Object? json) {
    if (json is! Map<String, dynamic>) {
      return (palette: null, errors: const ['The file is not a palette.']);
    }
    final errors = <String>[];

    final fileVersion = json['version'];
    if (fileVersion != null && fileVersion != version) {
      errors.add('Unsupported version: $fileVersion (expected $version).');
    }

    final rawName = json['name'];
    final name = rawName is String ? rawName.trim() : null;
    if (name == null || name.isEmpty) {
      errors.add('"name" is required.');
    } else if (name.length > maxNameLength) {
      errors.add('"name" is longer than $maxNameLength characters.');
    }

    final seed = _color(json['seed'], 'seed', errors, required: true);

    int? background;
    int? surface;
    int? highlight;
    final overrides = json['overrides'];
    if (overrides is Map<String, dynamic>) {
      for (final key in overrides.keys) {
        if (!_overrideKeys.contains(key)) {
          errors.add('Unknown override "$key".');
        }
      }
      background = _color(overrides['background'], 'background', errors);
      surface = _color(overrides['surface'], 'surface', errors);
      highlight = _color(
        overrides['lyricsHighlight'],
        'lyricsHighlight',
        errors,
      );
    } else if (overrides != null) {
      errors.add('"overrides" must be an object.');
    }

    final darkColors = [('background', background), ('surface', surface)];
    for (final (key, color) in darkColors) {
      if (color != null &&
          contrast(secondaryTextColor, color) < minTextContrast) {
        errors.add('"$key" is too light: text would be hard to read.');
      }
    }
    if (highlight != null &&
        contrast(highlight, background ?? defaultBackground) <
            minHighlightContrast) {
      errors.add('"lyricsHighlight" is too close to the background.');
    }

    if (errors.isNotEmpty || name == null || seed == null) {
      return (palette: null, errors: errors);
    }
    return (
      palette: Palette(
        name: name,
        seed: seed,
        background: background,
        surface: surface,
        lyricsHighlight: highlight,
      ),
      errors: const <String>[],
    );
  }

  /// The palette file content for [palette] (export). Overrides that are
  /// not set are left out.
  static Map<String, Object?> encode(Palette palette) {
    final overrides = {
      if (palette.background case final c?) 'background': toHex(c),
      if (palette.surface case final c?) 'surface': toHex(c),
      if (palette.lyricsHighlight case final c?) 'lyricsHighlight': toHex(c),
    };
    return {
      'name': palette.name,
      'version': version,
      'seed': toHex(palette.seed),
      if (overrides.isNotEmpty) 'overrides': overrides,
    };
  }

  /// `0xFF12C66B` → `#12C66B` (alpha dropped).
  static String toHex(int argb) =>
      '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// WCAG contrast ratio between two colors (1–21).
  static double contrast(int a, int b) {
    final la = _luminance(a);
    final lb = _luminance(b);
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  /// Reads `#RRGGBB` as opaque ARGB; adds an error when invalid.
  static int? _color(
    Object? value,
    String key,
    List<String> errors, {
    bool required = false,
  }) {
    if (value == null) {
      if (required) errors.add('"$key" is required.');
      return null;
    }
    if (value is! String || !_hex.hasMatch(value.trim())) {
      errors.add('"$key" must be a color like "#12C66B".');
      return null;
    }
    return 0xFF000000 | int.parse(value.trim().substring(1), radix: 16);
  }

  /// WCAG relative luminance of an ARGB color.
  static double _luminance(int argb) {
    double channel(int shift) {
      final c = ((argb >> shift) & 0xFF) / 255;
      return c <= 0.03928
          ? c / 12.92
          : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
  }
}
