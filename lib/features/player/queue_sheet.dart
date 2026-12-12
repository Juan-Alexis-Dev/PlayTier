import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/play_queue_repository.dart';
import '../../data/repositories/playback_repository.dart';
import '../../domain/models/queue_item.dart';
import '../../shared/widgets/cover_image.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/now_playing_indicator.dart';
import 'player_view_model.dart';
import 'queue_view_model.dart';
import '../../l10n/l10n.dart';

/// What plays now and what comes next (FR-18): the "Add to queue" tracks,
/// then the rest of the list PlayTier started. Opened from Now Playing
/// and the mini-player. Uses no Spotify calls.
class QueueSheet extends StatelessWidget {
  const QueueSheet({super.key});

  static Future<void> show(BuildContext context) {
    final queue = context.read<PlayQueueRepository>();
    final playback = context.read<PlaybackRepository>();

    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: 640,
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      builder: (_) => ChangeNotifierProvider(
        create: (_) => QueueViewModel(queue: queue, playback: playback)..init(),
        child: const QueueSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<QueueViewModel>();
    final queue = vm.queue;
    // Only what this sheet shows: the player notifies every second.
    final now = context.select<PlayerViewModel, _NowPlaying?>((p) {
      final state = p.state;
      return state == null
          ? null
          : (
              name: state.trackName,
              artists: state.artistNames.join(', '),
              coverUrl: state.coverUrl,
              playing: state.isPlaying,
            );
    });
    final upNext = queue.upNext;
    final firstUpNext = queue.cursor + 1;
    final l10n = context.l10n;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l10n.queue,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          if (now != null) ...[
            _Header(l10n.nowPlaying),
            SliverToBoxAdapter(child: _NowPlayingTile(now)),
          ],
          if (queue.queued.isNotEmpty) ...[
            _Header(l10n.queueNextInQueue),
            SliverList.builder(
              itemCount: queue.queued.length,
              itemBuilder: (context, index) => _QueueTile(queue.queued[index]),
            ),
          ],
          if (queue.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.queue_music,
                message: l10n.queueEmpty,
              ),
            )
          else if (queue.lost)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.queue_music,
                message: l10n.queueLost,
              ),
            )
          else ...[
            _Header(l10n.queueNextFrom(queue.name ?? 'PlayTier')),
            if (!queue.canJump)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(l10n.queueCannotJump),
                ),
              ),
            if (upNext.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Text(l10n.queueLastTrack),
                ),
              )
            else
              SliverList.builder(
                itemCount: upNext.length,
                itemBuilder: (context, index) => _QueueTile(
                  upNext[index],
                  onTap: vm.canJump
                      ? () => _playAt(context, vm, firstUpNext + index)
                      : null,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _playAt(
    BuildContext context,
    QueueViewModel vm,
    int index,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = await vm.playAt(index);
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

/// The parts of the player state the sheet shows.
typedef _NowPlaying = ({
  String name,
  String artists,
  String? coverUrl,
  bool playing,
});

class _Header extends StatelessWidget {
  const _Header(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}

class _NowPlayingTile extends StatelessWidget {
  const _NowPlayingTile(this.now);

  final _NowPlaying now;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: CoverImage(now.coverUrl),
      title: Text(now.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(now.artists, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: NowPlayingIndicator(playing: now.playing),
    );
  }
}

class _QueueTile extends StatelessWidget {
  const _QueueTile(this.item, {this.onTap});

  final QueueItem item;
  final VoidCallback? onTap;

  static String _formatDuration(Duration d) {
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: CoverImage(item.coverUrl),
      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: item.artists.isEmpty && !item.suggested
          ? null
          : Text(
              // A smart shuffle suggestion says so (FR-19.3).
              item.suggested
                  ? [
                      context.l10n.suggestion,
                      if (item.artists.isNotEmpty) item.artists,
                    ].join(' · ')
                  : item.artists,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.suggested) ...[
            Icon(
              Icons.auto_awesome,
              size: 18,
              semanticLabel: context.l10n.suggestion,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
          ],
          Text(_formatDuration(item.duration)),
        ],
      ),
      onTap: onTap,
    );
  }
}
