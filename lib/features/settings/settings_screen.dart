import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'settings_view_model.dart';
import 'widgets/levels_backup_section.dart';
import 'widgets/palette_picker.dart';

/// Settings tab. For now palettes (FR-15), like levels file (FR-3.5) and
/// the lyrics option (FR-13); the rest of the sections arrive with the
/// complete Settings screen.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SettingsViewModel>();
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('Palette', style: text.titleSmall),
          ),
          PalettePicker(vm: vm),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('Like levels', style: text.titleSmall),
          ),
          const LevelsBackupSection(),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('Lyrics', style: text.titleSmall),
          ),
          SwitchListTile(
            title: const Text('Show lyrics'),
            subtitle: const Text(
              'Lyrics button in Now Playing (synced lyrics from LRCLIB).',
            ),
            value: vm.lyricsEnabled,
            onChanged: vm.setLyricsEnabled,
          ),
        ],
      ),
    );
  }
}