import 'package:flutter/foundation.dart';

import '../../app/theme/preset_palettes.dart';
import '../../data/repositories/palette_import_exception.dart';
import '../../data/repositories/settings_repository.dart';
import '../../data/repositories/theme_repository.dart';
import '../../data/services/local/file_service_exception.dart';
import '../../domain/models/app_language.dart';
import '../../domain/models/home_playlists_option.dart';
import '../../domain/models/palette.dart';
import '../../domain/models/result.dart';
import '../../l10n/app_text.dart';
import '../../shared/error_message.dart';
import '../../domain/models/app_theme_mode.dart';

/// Outcome of an import/export for the View: a short [message], and
/// whether it failed (shown as a dialog) or worked (a snack bar).
typedef PaletteFileOutcome = ({bool failed, String message});

/// App-wide settings state: active palette (built-in or imported),
/// onboarding status and the lyrics option.
///
/// Grows into the full Settings screen state in v0.7.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._repository, {required this._themes});

  final SettingsRepository _repository;
  final ThemeRepository _themes;

  Palette _palette = PresetPalettes.defaultPalette;
  List<Palette> _imported = const [];
  bool _onboardingDone = false;
  bool _lyricsEnabled = true;
  AppLanguage _language = AppLanguage.system;
  AppThemeMode _themeMode = AppThemeMode.system;
  bool _fileBusy = false;

  Palette get palette => _palette;
  bool get onboardingDone => _onboardingDone;

  /// Built-in palettes first, then the imported ones (FR-15).
  List<Palette> get palettes => [...PresetPalettes.all, ..._imported];

  bool isImported(Palette palette) =>
      _imported.any((p) => p.name == palette.name);

  /// True while an import/export dialog is open (blocks repeated taps).
  bool get fileBusy => _fileBusy;

  /// Shows the Lyrics button in Now Playing (FR-13).
  bool get lyricsEnabled => _lyricsEnabled;

  /// Language of the app (FR-20.1).
  AppLanguage get language => _language;

  /// Light, dark or the device's mode (FR-15.1).
  AppThemeMode get themeMode => _themeMode;

  /// Loads saved values. Call once at startup.
  Future<void> load() async {
    _imported = await _themes.getImported();
    final paletteName = await _repository.getPaletteName();
    _palette =
        _imported.where((p) => p.name == paletteName).firstOrNull ??
        (paletteName == null
            ? PresetPalettes.defaultPalette
            : PresetPalettes.byName(paletteName));
    _onboardingDone = await _repository.isOnboardingDone();
    _lyricsEnabled = await _repository.isLyricsEnabled();
    _language = await _repository.getLanguage();
    _themeMode = await _repository.getThemeMode();
    notifyListeners();
  }

  /// Applies [language] at once and saves it (FR-20.1).
  Future<void> setLanguage(AppLanguage language) async {
    if (language == _language) return;
    _language = language;
    notifyListeners();
    await _repository.setLanguage(language);
  }

  /// Applies [mode] at once and saves it (FR-15.1).
  Future<void> setThemeMode(AppThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _repository.setThemeMode(mode);
  }

  /// Applies [palette] immediately without saving it (onboarding preview).
  void previewPalette(Palette palette) {
    _palette = palette;
    notifyListeners();
  }

  /// Applies [palette] and saves it (FR-15.6).
  Future<void> selectPalette(Palette palette) async {
    _palette = palette;
    notifyListeners();
    await _repository.setPaletteName(palette.name);
  }

  /// Imports a palette file and applies it. Null when cancelled.
  Future<PaletteFileOutcome?> importPalette() async {
    if (_fileBusy) return null;
    _setBusy(true);
    final result = await _themes.importPalette(
      reservedNames: {for (final p in PresetPalettes.all) p.name},
    );
    _setBusy(false);

    switch (result) {
      case Ok(value: null):
        return null;
      case Ok(:final value?):
        _imported = await _themes.getImported();
        await selectPalette(value);
        return (
          failed: false,
          message: AppText.current.paletteImportedMessage(value.name),
        );
      case Error(:final error):
        return (
          failed: true,
          message: _errorText(error, AppText.current.paletteImportFailed),
        );
    }
  }

  /// Saves [palette] as a file. Null when cancelled.
  Future<PaletteFileOutcome?> exportPalette(Palette palette) async {
    if (_fileBusy) return null;
    _setBusy(true);
    final result = await _themes.exportPalette(palette);
    _setBusy(false);

    return switch (result) {
      Ok(value: null) => null,
      Ok(:final value?) => (
        failed: false,
        message: AppText.current.savedTo(value),
      ),
      Error(:final error) => (
        failed: true,
        message: _errorText(error, AppText.current.paletteExportFailed),
      ),
    };
  }

  /// Deletes an imported palette; if it was active, goes back to the
  /// default. Returns an error message, or null.
  Future<String?> deletePalette(Palette palette) async {
    final result = await _themes.deleteImported(palette.name);
    if (result case Error()) return AppText.current.paletteDeleteFailed;
    _imported = await _themes.getImported();
    if (_palette.name == palette.name) {
      await selectPalette(PresetPalettes.defaultPalette);
    } else {
      notifyListeners();
    }
    return null;
  }

  /// Turns the lyrics option on or off and saves it.
  Future<void> setLyricsEnabled(bool enabled) async {
    _lyricsEnabled = enabled;
    notifyListeners();
    await _repository.setLyricsEnabled(enabled);
  }

  /// Saves every onboarding choice and marks onboarding as done.
  Future<void> completeOnboarding({
    required String mainPlaylistId,
    required HomePlaylistsOption homePlaylistsOption,
    required Palette palette,
  }) async {
    await _repository.setMainPlaylistId(mainPlaylistId);
    await _repository.setHomePlaylistsOption(homePlaylistsOption);
    await _repository.setPaletteName(palette.name);
    await _repository.setOnboardingDone(true);
    _palette = palette;
    _onboardingDone = true;
    notifyListeners();
  }

  void _setBusy(bool busy) {
    _fileBusy = busy;
    notifyListeners();
  }

  static String _errorText(Exception error, String fallback) => switch (error) {
    PaletteImportException(:final errors) => errors.join('\n'),
    final FileServiceException e => fileErrorText(e),
    _ => fallback,
  };
}
