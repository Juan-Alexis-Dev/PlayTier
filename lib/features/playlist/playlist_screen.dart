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
import '../../l10n/l10n.dart';
import '../../shared/widgets/skeleton.dart';
import '../../domain/models/shuffle_mode.dart';
import '../../domain/models/api_kind.dart';
import '../api_keys/missing_api_dialog.dart';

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
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (currentIndex != null)
            IconButton(
              tooltip: l10n.playlistShowPlaying,
              onPressed: () => _scrollToTrack(currentIndex, tracks.length),
              icon: const Icon(Icons.graphic_eq),
            ),
          IconButton(
            tooltip: l10n.playlistCheckChanges,
            onPressed: vm.syncing ? null : vm.sync,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: vm.syncing || vm.changingCover || vm.starting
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
                coverImage: vm.ownCover,
                label: vm.genre != null
                    ? l10n.playlistKindGenre
                    : vm.artistId != null
                    ? l10n.playlistKindArtist
                    : l10n.playlistKindPlaylist,
                trackCount: tracks.length,
                totalDuration: vm.totalDuration,
              ),
            ),
            SliverToBoxAdapter(
              child: ActionRow(
                showAddMusic: vm.canAddMusic,
                onPlay: tracks.isEmpty ? null : vm.play,
                onShuffle: tracks.isEmpty
                    ? null
                    : () => _shuffleWith(context, vm, vm.shuffleMode),
                shuffleMode: vm.shuffleMode,
                shuffling: vm.shuffling,
                onShuffleModeSelected: tracks.isEmpty
                    ? null
                    : (mode) => _shuffleWith(context, vm, mode),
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
                onMore: vm.canChangeCover && !vm.changingCover
                    ? () => _showPlaylistOptions(context, vm)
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
            if (tracks.isEmpty && (!vm.loaded || vm.syncing))
              const SliverToBoxAdapter(child: SkeletonTrackList())
            else if (tracks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: failedEmpty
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

  /// Options of the playlist itself: change its cover in Spotify.
  Future<void> _showPlaylistOptions(
    BuildContext context,
    PlaylistViewModel vm,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    // true: change it; false: back to the default (Liked page only).
    final change = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: Text(l10n.playlistChangeCover),
              subtitle: Text(
                vm.isLiked
                    ? l10n.likedChangeCoverSubtitle
                    : l10n.playlistChangeCoverSubtitle,
              ),
              onTap: () => Navigator.pop(context, true),
            ),
            if (vm.ownCover != null)
              ListTile(
                leading: const Icon(Icons.hide_image_outlined),
                title: Text(l10n.coverUseDefault),
                onTap: () => Navigator.pop(context, false),
              ),
          ],
        ),
      ),
    );
    if (change == null || !context.mounted) return;
    final message = change ? await vm.changeCover() : await vm.removeOwnCover();
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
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
    final l10n = context.l10n;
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
        message = await vm.addToQueue(track) ?? l10n.playlistAddedToQueue;
      case RemoveOption():
        if (vm.isMain && !await _confirmRemoveFromMain(context, track)) {
          return;
        }
        message =
            await vm.removeTrack(track) ?? l10n.playlistRemovedFrom(vm.name);
    }
    if (message != null) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Removing from the main playlist also deletes the like level and
  /// takes the track out of Genres and Artists (FR-2.4): ask first.
  Future<bool> _confirmRemoveFromMain(BuildContext context, Track track) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.playlistRemoveMainTitle),
        content: Text(l10n.playlistRemoveMainBody(track.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.commonRemove),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Empty list: filters with no match, levels hidden (Liked), nothing
  /// liked yet, an emptied virtual playlist or an empty playlist.
  Widget _emptyState(BuildContext context, PlaylistViewModel vm) {
    final l10n = context.l10n;
    if (vm.totalCount > 0) {
      if (vm.isLiked && vm.shownLevels.isEmpty) {
        return EmptyState(
          icon: Icons.filter_alt_off,
          message: l10n.playlistEmptyLevelsHidden,
        );
      }
      return EmptyState(
        icon: Icons.filter_alt_off,
        message: l10n.playlistEmptyNoMatch,
        actionLabel: vm.criteria.isEmpty ? null : l10n.clearFilters,
        onAction: vm.criteria.isEmpty ? null : vm.clearFilters,
      );
    }
    if (vm.isLiked) {
      return EmptyState(
        icon: Icons.star_border,
        message: l10n.playlistEmptyLiked,
      );
    }
    if (vm.genre != null || vm.artistId != null) {
      return EmptyState(
        icon: Icons.music_off,
        message: l10n.playlistEmptyVirtual,
      );
    }
    return EmptyState(
      icon: Icons.queue_music,
      message: l10n.playlistEmptyNoTracks,
      actionLabel: vm.canAddMusic ? l10n.addMusic : null,
      onAction: vm.canAddMusic ? () => _addMusic(context, vm) : null,
    );
  }

  /// Opens the search to fill this playlist (FR-9.4). A permanent
  /// playlist is read again from Spotify afterwards; the main playlist
  /// updates by itself through the database.
  /// Shuffles in [mode]. The smart shuffle without the ListenBrainz token
  /// first explains it; if no token is added, the normal shuffle plays
  /// (FR-19.4).
  Future<void> _shuffleWith(
    BuildContext context,
    PlaylistViewModel vm,
    ShuffleMode mode,
  ) async {
    if (mode.isSmart && !vm.canSmartShuffle) {
      await showMissingApiDialog(
        context,
        kind: ApiKind.listenBrainz,
        feature: context.l10n.smartShuffleFeature,
      );
    }
    await vm.shuffleWith(mode);
  }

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
