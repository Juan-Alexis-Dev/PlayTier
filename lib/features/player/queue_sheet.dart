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

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Queue',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          if (now != null) ...[
            const _Header('Now playing'),
            SliverToBoxAdapter(child: _NowPlayingTile(now)),
          ],
          if (queue.queued.isNotEmpty) ...[
            const _Header('Next in queue'),
            SliverList.builder(
              itemCount: queue.queued.length,
              itemBuilder: (context, index) => _QueueTile(queue.queued[index]),
            ),
          ],
          if (queue.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.queue_music,
                message:
                    'Nothing here yet. Play or shuffle a list in PlayTier '
                    'to see what comes next.',
              ),
            )
          else if (queue.lost)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.queue_music,
                message:
                    'Something PlayTier did not start is playing, so what '
                    'comes next is unknown. The queue comes back when the '
                    'list PlayTier started plays again.',
              ),
            )
          else ...[
            _Header('Next from ${queue.name ?? 'PlayTier'}'),
            if (!queue.canJump)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    'Started with Play: to start from another track, tap '
                    'it in the playlist.',
                  ),
                ),
              ),
            if (upNext.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Text('This is the last track of the list.'),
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
      subtitle: item.artists.isEmpty
          ? null
          : Text(item.artists, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(_formatDuration(item.duration)),
      onTap: onTap,
    );
  }
}
