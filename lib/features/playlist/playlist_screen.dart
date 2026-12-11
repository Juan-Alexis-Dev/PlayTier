// May already come with material_ui; explicit so `RenderSliver` is found.
// ignore: unnecessary_import
import 'package:flutter/rendering.dart' show RenderSliver;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../domain/models/track.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_view.dart';
import '../../shared/widgets/loading_view.dart';
import '../filters/filter_sheet.dart';
import '../player/player_view_model.dart';
import '../search_discover/add_music_screen.dart';
import 'playlist_view_model.dart';
import 'widgets/action_row.dart';
import 'widgets/active_filters_bar.dart';
import 'widgets/level_filter_bar.dart';
import 'widgets/playlist_header.dart';
import 'widgets/sort_sheet.dart';
import 'widgets/track_options_sheet.dart';
import 'widgets/track_tile.dart';

/// Spotify-like playlist view: header, action row and track list.
///
/// The track Spotify is playing is highlighted in the list, and a button
/// in the app bar scrolls to it (FR-11.11).
class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  /// From this width the "More options" button is shown on each track
  /// (desktop); narrower screens use a long press.
  static const _moreButtonBreakpoint = 600.0;

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  final _scrollController = ScrollController();

  /// On the track list sliver, to know where it starts and how tall a
  /// row is.
  final _listKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PlaylistViewModel>();
    final theme = Theme.of(context);
    final error = vm.errorMessage;
    final tracks = vm.tracks;
    // Nothing to show and the last load failed: the error fills the page
    // instead of an "empty playlist" message.
    final failedEmpty = tracks.isEmpty && vm.totalCount == 0 && error != null;
    final showMore =
        MediaQuery.sizeOf(context).width >=
        PlaylistScreen._moreButtonBreakpoint;
    // Only the playing track and play/pause: the player notifies every
    // second while playing, but this screen rebuilds only when these change.
    final player = context
        .select<PlayerViewModel, ({String? trackId, bool playing})>(
          (p) => (trackId: p.state?.trackId, playing: p.isPlaying),
        );
    final currentIndex = vm.indexOfTrack(player.trackId);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (currentIndex != null)
            IconButton(
              tooltip: 'Show playing track',
              onPressed: () => _scrollToTrack(currentIndex, tracks.length),
              icon: const Icon(Icons.graphic_eq),
            ),
          IconButton(
            tooltip: 'Check for changes',
            onPressed: vm.syncing ? null : vm.sync,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: vm.syncing
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: vm.sync,
        child: CustomScrollView(
          controller: _scrollController,
          // Lets pull-to-refresh work even with a short list.
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: PlaylistHeader(
                name: vm.name,
                coverUrl: vm.coverUrl,
                coverUrls: vm.coverUrls,
                label: vm.genre != null
                    ? 'Genre'
                    : vm.artistId != null
                    ? 'Artist'
                    : 'Playlist',
                trackCount: tracks.length,
                totalDuration: vm.totalDuration,
              ),
            ),
            SliverToBoxAdapter(
              child: ActionRow(
                showAddMusic: vm.canAddMusic,
                onPlay: tracks.isEmpty ? null : vm.play,
                onShuffle: tracks.isEmpty ? null : vm.shuffle,
                shuffleMode: vm.shuffleMode,
                onShuffleModeSelected: tracks.isEmpty ? null : vm.shuffleWith,
                onSort: vm.totalCount == 0
                    ? null
                    : () => SortSheet.show(
                        context,
                        current: vm.sort,
                        onSelected: vm.setSort,
                      ),
                onNewSubplaylist: vm.totalCount == 0
                    ? null
                    : () => _openFilters(context, vm),
                onAddMusic: vm.canAddMusic && vm.loaded
                    ? () => _addMusic(context, vm)
                    : null,
              ),
            ),
            if (vm.isLiked && vm.totalCount > 0)
              SliverToBoxAdapter(
                child: LevelFilterBar(
                  levels: PlaylistViewModel.likedLevels,
                  shown: vm.shownLevels,
                  onToggle: vm.toggleLevel,
                ),
              ),
            if (vm.isCustomized)
              SliverToBoxAdapter(
                child: ActiveFiltersBar(
                  criteria: vm.criteria,
                  sort: vm.sort,
                  shown: tracks.length,
                  total: vm.totalCount,
                  onEditFilters: () => _openFilters(context, vm),
                  onClearFilters: vm.clearFilters,
                  onClearSort: () => vm.setSort(null),
                  onCreatePlaylist: tracks.isEmpty
                      ? null
                      : () => context.push(
                          AppRoutes.preview,
                          extra: vm.createDraft(),
                        ),
                ),
              ),
            if (error != null && !failedEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    error,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            if (tracks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: !vm.loaded || vm.syncing
                      ? const LoadingView()
                      : failedEmpty
                      ? ErrorView(message: error, onRetry: vm.sync)
                      : _emptyState(context, vm),
                ),
              )
            else
              SliverList.builder(
                key: _listKey,
                itemCount: tracks.length,
                itemBuilder: (context, index) {
                  final track = tracks[index];
                  return TrackTile(
                    track: track,
                    artists: vm.artistsOf(track),
                    level: vm.levelOf(track),
                    isCurrent: index == currentIndex,
                    isPlaying: player.playing,
                    onTap: () => vm.playFrom(index),
                    onLongPress: () => _showOptions(context, vm, track),
                    onMore: showMore
                        ? () => _showOptions(context, vm, track)
                        : null,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Scrolls so the row at [index] is in the middle of the screen.
  ///
  /// Every row has the same height, so the list's scroll extent divided
  /// by [count] is the row height, even for rows not built yet.
  void _scrollToTrack(int index, int count) {
    final sliver = _listKey.currentContext?.findRenderObject();
    final geometry = sliver is RenderSliver ? sliver.geometry : null;
    if (sliver is! RenderSliver ||
        geometry == null ||
        count == 0 ||
        !_scrollController.hasClients) {
      return;
    }
    final rowHeight = geometry.scrollExtent / count;
    final position = _scrollController.position;
    final target =
        sliver.constraints.precedingScrollExtent +
        index * rowHeight -
        (position.viewportDimension - rowHeight) / 2;
    final offset = target
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(offset);
    } else {
      _scrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  /// Opens the track options (no playback): saves the chosen level, adds
  /// the track to Spotify's queue or removes it from this playlist.
  Future<void> _showOptions(
    BuildContext context,
    PlaylistViewModel vm,
    Track track,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final option = await TrackOptionsSheet.show(
      context,
      track: track,
      artists: vm.artistsOf(track),
      level: vm.levelOf(track),
      canRemove: vm.canRemove,
    );
    if (!context.mounted) return;
    final String? message;
    switch (option) {
      case null:
        return;
      case SetLevelOption(:final level):
        message = await vm.setLevel(track, level);
      case AddToQueueOption():
        message = await vm.addToQueue(track) ?? 'Added to queue.';
      case RemoveOption():
        if (vm.isMain && !await _confirmRemoveFromMain(context, track)) {
          return;
        }
        message = await vm.removeTrack(track) ?? 'Removed from ${vm.name}.';
    }
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Removing from the main playlist also deletes the like level and
  /// takes the track out of Genres and Artists (FR-2.4): ask first.
  Future<bool> _confirmRemoveFromMain(BuildContext context, Track track) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove from main playlist?'),
        content: Text(
          '"${track.name}" will be removed from your main playlist in '
          'Spotify, from its genre and artist playlists, and its like '
          'level will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Empty list: filters with no match, levels hidden (Liked), nothing
  /// liked yet, an emptied virtual playlist or an empty playlist.
  Widget _emptyState(BuildContext context, PlaylistViewModel vm) {
    if (vm.totalCount > 0) {
      if (vm.isLiked && vm.shownLevels.isEmpty) {
        return const EmptyState(
          icon: Icons.filter_alt_off,
          message: 'Every level is hidden. Turn one on above.',
        );
      }
      return EmptyState(
        icon: Icons.filter_alt_off,
        message: 'No tracks match these filters.',
        actionLabel: vm.criteria.isEmpty ? null : 'Clear filters',
        onAction: vm.criteria.isEmpty ? null : vm.clearFilters,
      );
    }
    if (vm.isLiked) {
      return const EmptyState(
        icon: Icons.star_border,
        message:
            'No liked tracks yet. Give a track 2 or more stars in Now '
            'Playing or from its options.',
      );
    }
    if (vm.genre != null || vm.artistId != null) {
      return const EmptyState(
        icon: Icons.music_off,
        message:
            'No tracks left here. They were removed from the main '
            'playlist.',
      );
    }
    return EmptyState(
      icon: Icons.queue_music,
      message: 'This playlist has no playable tracks yet.',
      actionLabel: vm.canAddMusic ? 'Add music' : null,
      onAction: vm.canAddMusic ? () => _addMusic(context, vm) : null,
    );
  }

  /// Opens the search to fill this playlist (FR-9.4). A permanent
  /// playlist is read again from Spotify afterwards; the main playlist
  /// updates by itself through the database.
  Future<void> _addMusic(BuildContext context, PlaylistViewModel vm) async {
    await context.push(
      AppRoutes.addMusic,
      extra: AddMusicTarget(
        name: vm.name,
        playlistId: vm.playlistId,
        trackIds: vm.trackIds,
      ),
    );
    if (vm.playlistId != null) await vm.sync();
  }

  Future<void> _openFilters(BuildContext context, PlaylistViewModel vm) async {
    final criteria = await FilterSheet.show(context, vm.createFilterViewModel);
    if (criteria != null) vm.setFilters(criteria);
  }
}
