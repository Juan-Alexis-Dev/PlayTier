import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/models/app_language.dart';
import '../../l10n/l10n.dart';
import 'settings_view_model.dart';
import 'widgets/about_section.dart';
import 'widgets/api_keys_section.dart';
import 'widgets/app_background_tile.dart';
import 'widgets/level_notification_section.dart';
import 'widgets/levels_backup_section.dart';
import 'widgets/library_section.dart';
import 'widgets/palette_picker.dart';
import 'widgets/playback_cover_section.dart';
import '../../domain/models/app_theme_mode.dart';

/// Settings tab (screen 5): library and account (FR-1.5), API keys, like
/// levels file (FR-3.5), playback playlist cover, palettes and background
/// image (FR-15), lyrics (FR-13), level notification on Android (FR-22),
/// about and attributions.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            children: [
              const LibrarySection(header: _header),
              const Divider(),
              _header(l10n.settingsLanguage),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                // Language names in their own language, so anyone can
                // find theirs (FR-20.1).
                child: SegmentedButton<AppLanguage>(
                  segments: [
                    ButtonSegment(
                      value: AppLanguage.system,
                      icon: const Icon(Icons.phone_android),
                      label: Text(l10n.languageSystem),
                    ),
                    const ButtonSegment(
                      value: AppLanguage.spanish,
                      label: Text('Español'),
                    ),
                    const ButtonSegment(
                      value: AppLanguage.english,
                      label: Text('English'),
                    ),
                  ],
                  selected: {vm.language},
                  onSelectionChanged: (selected) =>
                      vm.setLanguage(selected.single),
                ),
              ),
              const Divider(),
              _header(l10n.settingsApiKeys),
              const ApiKeysSection(),
              const Divider(),
              _header(l10n.settingsLikeLevels),
              const LevelsBackupSection(),
              const Divider(),
              _header(l10n.settingsPlaybackCover),
              const PlaybackCoverSection(),
              const Divider(),
              _header(l10n.settingsPalette),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: SegmentedButton<AppThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: AppThemeMode.system,
                      icon: const Icon(Icons.brightness_auto),
                      label: Text(l10n.themeModeSystem),
                    ),
                    ButtonSegment(
                      value: AppThemeMode.light,
                      icon: const Icon(Icons.light_mode),
                      label: Text(l10n.themeModeLight),
                    ),
                    ButtonSegment(
                      value: AppThemeMode.dark,
                      icon: const Icon(Icons.dark_mode),
                      label: Text(l10n.themeModeDark),
                    ),
                  ],
                  selected: {vm.themeMode},
                  onSelectionChanged: (selected) =>
                      vm.setThemeMode(selected.single),
                ),
              ),
              PalettePicker(vm: vm),
              const AppBackgroundTile(),
              const Divider(),
              _header(l10n.settingsLyrics),
              SwitchListTile(
                secondary: const Icon(Icons.lyrics_outlined),
                title: Text(l10n.settingsShowLyrics),
                subtitle: Text(l10n.settingsShowLyricsSubtitle),
                value: vm.lyricsEnabled,
                onChanged: vm.setLyricsEnabled,
              ),
              const LevelNotificationSection(header: _header),
              const Divider(),
              _header(l10n.about),
              const AboutSection(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// Section title.
Widget _header(String title) => _SectionHeader(title);

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
