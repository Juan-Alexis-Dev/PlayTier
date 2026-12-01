import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/home_playlists_option.dart';
import '../../../domain/models/playlist_summary.dart';
import '../library_settings_view_model.dart';

/// Settings → Account and Library: main playlist, Home playlists option,
/// manual sync and log out (FR-1.5). Creates its own ViewModel.
class LibrarySection extends StatelessWidget {
  const LibrarySection({super.key, required this.header});

  /// Builds a section title ("Library", "Account").
  final Widget Function(String title) header;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => LibrarySettingsViewModel(
        auth: context.read(),
        settings: context.read(),
        library: context.read(),
        playlists: context.read(),
        genres: context.read(),
      )..init(),
      child: _Tiles(header: header),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.header});

  final Widget Function(String title) header;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LibrarySettingsViewModel>();
    final busy = vm.syncing || vm.loadingChoices;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header('Library'),
        ListTile(
          leading: const Icon(Icons.queue_music),
          title: const Text('Main playlist'),
          subtitle: Text(vm.mainName ?? 'Not selected'),
          trailing: vm.loadingChoices
              ? const _SmallSpinner()
              : const Icon(Icons.chevron_right),
          enabled: !busy,
          onTap: () => _chooseMain(context, vm),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.library_music_outlined),
          title: const Text('Show my other Spotify playlists in Home'),
          subtitle: const Text(
            'Off: only playlists created with PlayTier',
          ),
          value: vm.homeOption == HomePlaylistsOption.includeSpotify,
          onChanged: (on) => vm.setHomeOption(
            on
                ? HomePlaylistsOption.includeSpotify
                : HomePlaylistsOption.appOnly,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.sync),
          title: const Text('Sync now'),
          subtitle: Text('Last sync: ${_format(vm.lastSyncedAt)}'),
          trailing: vm.syncing ? const _SmallSpinner() : null,
          enabled: !busy,
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            final message = await vm.syncNow();
            messenger.showSnackBar(SnackBar(content: Text(message)));
          },
        ),
        const Divider(),
        header('Account'),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const Text('Log out of Spotify'),
          subtitle: const Text('Levels and settings stay on this device'),
          onTap: () => _logout(context, vm),
        ),
      ],
    );
  }

  Future<void> _chooseMain(
    BuildContext context,
    LibrarySettingsViewModel vm,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final choices = await vm.loadChoices();
    if (!context.mounted) return;
    if (choices == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not load your playlists.')),
      );
      return;
    }

    final chosen = await showModalBottomSheet<PlaylistSummary>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: 640,
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      builder: (sheetContext) => ListView(
        shrinkWrap: true,
        children: [
          for (final p in choices)
            ListTile(
              leading: _Cover(url: p.coverUrl),
              title: Text(p.name),
              subtitle: Text('${p.trackCount} tracks'),
              trailing: p.id == vm.mainPlaylistId
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.of(sheetContext).pop(p),
            ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (chosen == null || chosen.id == vm.mainPlaylistId) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Use "${chosen.name}" as main playlist?'),
        content: const Text(
          'Tracks that are not in it leave PlayTier, and their like levels '
          'are deleted. Export your like levels first if you may come back.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Change'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (confirmed != true) return;

    final message = await vm.changeMainPlaylist(chosen);
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _logout(
    BuildContext context,
    LibrarySettingsViewModel vm,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to log in to Spotify again. Your levels, '
          'playlists and settings stay on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true) await vm.logout();
  }

  static String _format(DateTime? date) {
    if (date == null) return 'never';
    final d = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}';
  }
}

class _SmallSpinner extends StatelessWidget {
  const _SmallSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final src = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox.square(
        dimension: 40,
        child: src == null
            ? const Icon(Icons.queue_music)
            : Image.network(
                src,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.queue_music),
              ),
      ),
    );
  }
}