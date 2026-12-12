import 'package:material_ui/material_ui.dart';

import '../../domain/models/palette.dart';
import 'app_colors.dart';

/// Builds the app's [ThemeData] from a [Palette] (FR-15.1, FR-15.3).
///
/// Both modes come from the palette's seed. The overrides (background,
/// surface, lyrics highlight) are dark colors, so they apply to dark mode
/// only; light mode uses the generated scheme as is.
class AppTheme {
  const AppTheme._();

  static ThemeData dark(Palette palette) {
    final surface = palette.surface;
    final background = palette.background;
    final highlight = palette.lyricsHighlight;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: Color(palette.seed),
      brightness: Brightness.dark,
      surface: surface == null ? null : Color(surface),
    );

    return _build(
      colorScheme,
      background: background == null ? null : Color(background),
      lyricsHighlight: highlight == null ? null : Color(highlight),
    );
  }

  static ThemeData light(Palette palette) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: Color(palette.seed),
      brightness: Brightness.light,
    );
    return _build(colorScheme);
  }

  static ThemeData _build(
    ColorScheme colorScheme, {
    Color? background,
    Color? lyricsHighlight,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background ?? colorScheme.surface,
      extensions: [
        AppColors(lyricsHighlight: lyricsHighlight ?? colorScheme.primary),
      ],
    );
  }
}
