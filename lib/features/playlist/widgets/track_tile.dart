import 'package:material_ui/material_ui.dart';

import '../../../domain/models/track.dart';
import '../../../shared/widgets/cover_image.dart';
import '../../../shared/widgets/now_playing_indicator.dart';
import '../../../l10n/l10n.dart';

/// One row of the track list: cover, name, artists, like level badge and
/// duration.
///
/// The track Spotify is playing ([isCurrent]) is highlighted with a theme
/// color and equalizer bars over its cover (FR-11.11). The row keeps the
/// same height, so the list can scroll to it by index.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.artists,
    this.level,
    this.onTap,
    this.onLongPress,
    this.onMore,
    this.onRemove,
    this.action,
    this.isCurrent = false,
    this.isPlaying = false,
  });

  final Track track;

  /// Artist names already joined ("A, B").
  final String artists;

  /// Like level; a "★N" badge is shown before the duration for 2–5.
  final int? level;

  final VoidCallback? onTap;

  /// Opens the track options (e.g. set the level) on phones.
  final VoidCallback? onLongPress;

  /// Shows a "More options" button after the duration (desktop).
  final VoidCallback? onMore;

  /// Shows a remove button next to the duration (preview screen).
  final VoidCallback? onRemove;

  /// Extra widget after the duration (e.g. the "Add" button in Search).
  final Widget? action;

  /// This is the track Spotify is playing (or has paused).
  final bool isCurrent;

  /// Spotify is playing (not paused); only used when [isCurrent].
  final bool isPlaying;

  static String _formatDuration(Duration d) {
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final level = this.level;
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      selected: isCurrent,
      selectedTileColor: colors.primaryContainer.withValues(alpha: 0.35),
      leading: isCurrent
          ? _PlayingCover(url: track.coverUrl, playing: isPlaying)
          : CoverImage(track.coverUrl),
      title: Text(track.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(artists, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (level != null && level >= 2) ...[
            _LevelBadge(level),
            const SizedBox(width: 12),
          ],
          Text(_formatDuration(track.duration)),
          if (onRemove != null)
            IconButton(
              tooltip: context.l10n.commonRemove,
              icon: const Icon(Icons.remove_circle_outline),
              onPressed: onRemove,
            ),
          if (onMore != null)
            IconButton(
              tooltip: context.l10n.moreOptions,
              icon: const Icon(Icons.more_vert),
              onPressed: onMore,
            ),
          ?action,
        ],
      ),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}

/// Cover with a dark layer and the equalizer bars on top.
class _PlayingCover extends StatelessWidget {
  const _PlayingCover({required this.url, required this.playing});

  final String? url;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox.square(
      dimension: 48,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CoverImage(url),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: ColoredBox(color: colors.scrim.withValues(alpha: 0.5)),
          ),
          // `primaryFixed` is light in dark and light mode: readable on
          // the dark layer either way.
          Center(
            child: NowPlayingIndicator(
              playing: playing,
              color: colors.primaryFixed,
            ),
          ),
        ],
      ),
    );
  }
}

/// "★3": the like level of a liked track.
class _LevelBadge extends StatelessWidget {
  const _LevelBadge(this.level);

  final int level;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Tooltip(
      message: context.l10n.levelN(level),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star, size: 16, color: colors.primary),
          const SizedBox(width: 2),
          Text(
            '$level',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: colors.primary),
          ),
        ],
      ),
    );
  }
}
