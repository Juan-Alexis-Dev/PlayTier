import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/home_playlists_option.dart';
import '../../../domain/models/playlist_summary.dart';
import '../../../shared/widgets/cover_image.dart';
import '../library_settings_view_model.dart';
import '../../../l10n/l10n.dart';
import '../../../domain/models/main_playlist.dart';
import '../../../shared/widgets/liked_songs_cover.dart';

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
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header(l10n.settingsLibrary),
        ListTile(
          leading: const Icon(Icons.queue_music),
          title: Text(l10n.settingsMainPlaylist),
          subtitle: Text(vm.mainName ?? l10n.settingsNotSelected),
          trailing: vm.loadingChoices
              ? const _SmallSpinner()
              : const Icon(Icons.chevron_right),
          enabled: !busy,
          onTap: () => _chooseMain(context, vm),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.library_music_outlined),
          title: Text(l10n.settingsShowSpotifyPlaylists),
          subtitle: Text(l10n.settingsShowSpotifyPlaylistsSubtitle),
          value: vm.homeOption == HomePlaylistsOption.includeSpotify,
          onChanged: (on) => vm.setHomeOption(
            on
                ? HomePlaylistsOption.includeSpotify
                : HomePlaylistsOption.appOnly,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.sync),
          title: Text(l10n.settingsSyncNow),
          subtitle: Text(l10n.settingsLastSync(_format(l10n, vm.lastSyncedAt))),
          trailing: vm.syncing ? const _SmallSpinner() : null,
          enabled: !busy,
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            final message = await vm.syncNow();
            messenger.showSnackBar(SnackBar(content: Text(message)));
          },
        ),
        const Divider(),
        header(l10n.settingsAccount),
        ListTile(
          leading: const Icon(Icons.logout),
          title: Text(l10n.settingsLogOutSpotify),
          subtitle: Text(l10n.settingsLogOutSubtitle),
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
    final l10n = context.l10n;
    final choices = await vm.loadChoices();
    if (!context.mounted) return;
    if (choices == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errorLoadPlaylists)));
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
          // Liked Songs first: one more option, not instead of the
          // user's playlists (FR-16.1).
          ListTile(
            leading: const LikedSongsCover(),
            title: Text(l10n.likedSongs),
            subtitle: Text(l10n.likedSongsSubtitle),
            trailing: MainPlaylist.isLikedSongs(vm.mainPlaylistId)
                ? const Icon(Icons.check)
                : null,
            onTap: () => Navigator.of(sheetContext).pop(
              PlaylistSummary(
                id: MainPlaylist.likedSongsId,
                name: l10n.likedSongs,
                trackCount: 0,
                type: PlaylistType.spotify,
              ),
            ),
          ),
          for (final p in choices)
            ListTile(
              leading: _Cover(url: p.coverUrl),
              title: Text(p.name),
              subtitle: Text(l10n.trackCount(p.trackCount)),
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
        title: Text(l10n.settingsUseAsMainTitle(chosen.name)),
        content: Text(l10n.settingsUseAsMainBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.settingsChange),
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
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.settingsLogOutTitle),
        content: Text(l10n.settingsLogOutBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.settingsLogOut),
          ),
        ],
      ),
    );
    if (confirmed == true) await vm.logout();
  }

  static String _format(AppLocalizations l10n, DateTime? date) {
    if (date == null) return l10n.settingsNever;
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
  Widget build(BuildContext context) =>
      CoverImage(url, size: 40, placeholderIcon: Icons.queue_music);
}
