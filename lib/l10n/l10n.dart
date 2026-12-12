import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

/// Delegates for `MaterialApp`: the app's texts plus Material's own
/// (FR-20).
///
/// Not `AppLocalizations.localizationsDelegates`: on Flutter 3.50.0/3.50.1
/// that list still uses `flutter_localizations`, and non-English locales
/// fail at runtime with material_ui (Flutter issue 191072).
List<LocalizationsDelegate<dynamic>> get appLocalizationsDelegates => [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// English texts, used when a widget is built without the app's
/// delegates (e.g. widget tests that pump one widget).
final AppLocalizations _english = lookupAppLocalizations(const Locale('en'));

/// `context.l10n.someText` in widgets.
extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ?? _english;
}
