import 'package:material_ui/material_ui.dart';

import '../../../domain/models/shuffle_mode.dart';
import '../../../l10n/l10n.dart';

/// Play, Shuffle, Sort, New subplaylist, Add music, More options.
///
/// Every callback is optional: a null callback shows a disabled button.
/// Play, Shuffle, Sort and New subplaylist are wired; Add music (v0.5)
/// and More options come later. [showAddMusic] false hides Add music
/// (virtual playlists, FR-9.5).
///
/// Shuffle shows its mode ([shuffleMode]); the arrow next to it picks
/// another mode and shuffles with it (FR-4.8).
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    this.onPlay,
    this.onShuffle,
    this.shuffleMode = ShuffleMode.byLevels,
    this.shuffling = false,
    this.onShuffleModeSelected,
    this.onSort,
    this.onNewSubplaylist,
    this.onAddMusic,
    this.onMore,
    this.showAddMusic = true,
  });

  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;
  final ShuffleMode shuffleMode;

  /// A Shuffle is starting: a spinner, and "Finding suggestions…" for the
  /// smart modes, so a slow start does not look like nothing happened.
  final bool shuffling;

  /// A mode chosen in the menu next to Shuffle; null disables the menu.
  final ValueChanged<ShuffleMode>? onShuffleModeSelected;
  final VoidCallback? onSort;
  final VoidCallback? onNewSubplaylist;
  final VoidCallback? onAddMusic;
  final VoidCallback? onMore;
  final bool showAddMusic;

  /// Text of the Shuffle button.
  static String shuffleLabel(AppLocalizations l10n, ShuffleMode mode) =>
      switch (mode) {
        ShuffleMode.normal => l10n.shuffleNormal,
        ShuffleMode.byLevels => l10n.shuffleByLevels,
        ShuffleMode.smartSimple => l10n.shuffleSmartSimple,
        ShuffleMode.smart => l10n.shuffleSmart,
      };

  /// Text of each option in the mode menu.
  static String _modeDescription(AppLocalizations l10n, ShuffleMode mode) =>
      switch (mode) {
        ShuffleMode.normal => l10n.shuffleNormalDescription,
        ShuffleMode.byLevels => l10n.shuffleByLevelsDescription,
        ShuffleMode.smartSimple => l10n.shuffleSmartSimpleDescription,
        ShuffleMode.smart => l10n.shuffleSmartDescription,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: onPlay,
            icon: const Icon(Icons.play_arrow),
            label: Text(l10n.playAction),
          ),
          FilledButton.tonalIcon(
            onPressed: onShuffle,
            icon: shuffling
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.shuffle),
            label: Text(
              shuffling && shuffleMode.isSmart
                  ? l10n.smartShuffleSearching
                  : shuffleLabel(l10n, shuffleMode),
            ),
          ),
          PopupMenuButton<ShuffleMode>(
            tooltip: l10n.shuffleMode,
            enabled: onShuffleModeSelected != null,
            icon: const Icon(Icons.arrow_drop_down),
            initialValue: shuffleMode,
            onSelected: onShuffleModeSelected,
            itemBuilder: (context) => [
              for (final mode in ShuffleMode.values)
                CheckedPopupMenuItem(
                  value: mode,
                  checked: mode == shuffleMode,
                  child: Text(_modeDescription(l10n, mode)),
                ),
            ],
          ),
          IconButton(
            onPressed: onSort,
            tooltip: l10n.sort,
            icon: const Icon(Icons.sort),
          ),
          IconButton(
            onPressed: onNewSubplaylist,
            tooltip: l10n.newSubplaylist,
            icon: const Icon(Icons.filter_list),
          ),
          if (showAddMusic)
            IconButton(
              onPressed: onAddMusic,
              tooltip: l10n.addMusic,
              icon: const Icon(Icons.playlist_add),
            ),
          IconButton(
            onPressed: onMore,
            tooltip: l10n.moreOptions,
            icon: const Icon(Icons.more_vert),
          ),
        ],
      ),
    );
  }
}
