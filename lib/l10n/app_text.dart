import 'dart:ui' show Locale;

import 'app_localizations.dart';

/// Texts for code without a `BuildContext`: ViewModels, repositories and
/// shared helpers (FR-20.2).
///
/// `App` sets [current] to the language on screen every time it builds,
/// so a message made after a language change is in the new language; one
/// already on screen keeps its language until it is shown again. English
/// until `App` runs, so unit tests see English texts.
abstract final class AppText {
  static AppLocalizations _current = lookupAppLocalizations(
    const Locale('en'),
  );

  /// The texts of the language on screen.
  static AppLocalizations get current => _current;

  /// Called by `App` with the texts of the resolved locale.
  static void use(AppLocalizations texts) => _current = texts;
}
