import 'package:material_ui/material_ui.dart';

import '../../../domain/models/like_level.dart';
import '../../../domain/models/track.dart';
import '../../../shared/widgets/cover_image.dart';
import '../../../shared/widgets/level_stars.dart';
import '../../../l10n/l10n.dart';

/// What the user chose in [TrackOptionsSheet].
sealed class TrackOption {
  const TrackOption();
}

/// A star was tapped: save this like level (FR-3.3).
final class SetLevelOption extends TrackOption {
  const SetLevelOption(this.level);
  final int level;
}

/// "Add to queue" (Spotify's queue).
final class AddToQueueOption extends TrackOption {
  const AddToQueueOption();
}

/// "Remove from playlist".
final class RemoveOption extends TrackOption {
  const RemoveOption();
}

/// Options of a track in a list, without playing it: like level, "Add to
/// queue" and, when [canRemove], "Remove from playlist".
///
/// Tapping a star or an option closes the sheet with the choice. A null
/// [level] means the track is not in the main playlist: the stars are
/// disabled.
class TrackOptionsSheet extends StatelessWidget {
  const TrackOptionsSheet({
    super.key,
    required this.track,
    required this.artists,
    required this.level,
    this.canRemove = false,
  });

  final Track track;
  final String artists;
  final int? level;
  final bool canRemove;

  /// Returns the choice, or null if dismissed.
  static Future<TrackOption?> show(
    BuildContext context, {
    required Track track,
    required String artists,
    required int? level,
    bool canRemove = false,
  }) {
    return showModalBottomSheet<TrackOption>(
      context: context,
      showDragHandle: true,
      builder: (_) => TrackOptionsSheet(
        track: track,
        artists: artists,
        level: level,
        canRemove: canRemove,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final level = this.level;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CoverImage(track.coverUrl, size: 56),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.name,
                        style: text.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        artists,
                        style: text.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LevelStars(
              level: level ?? LikeLevel.min,
              onChanged: level == null
                  ? null
                  : (n) => Navigator.of(context).pop(SetLevelOption(n)),
            ),
            if (level == null)
              Text(
                context.l10n.notInMainNoLevel,
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.queue_music),
              title: Text(context.l10n.addToQueue),
              onTap: () => Navigator.of(context).pop(const AddToQueueOption()),
            ),
            if (canRemove)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.remove_circle_outline),
                title: Text(context.l10n.removeFromPlaylist),
                onTap: () => Navigator.of(context).pop(const RemoveOption()),
              ),
          ],
        ),
      ),
    );
  }
}
