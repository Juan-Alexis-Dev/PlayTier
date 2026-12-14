import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../domain/engines/virtual_playlists.dart';
import '../../domain/models/playlist_summary.dart';
import '../../domain/models/shuffle_mode.dart';
import '../../shared/widgets/card_grid.dart';
import '../../shared/widgets/cover_image.dart';
import '../../shared/widgets/cover_mosaic.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_view.dart';
import '../../shared/widgets/playlist_card.dart';
import '../../shared/widgets/skeleton.dart';
import '../player/player_view_model.dart';
import 'home_view_model.dart';
import '../../l10n/l10n.dart';
import '../../domain/models/api_kind.dart';
import '../api_keys/missing_api_dialog.dart';

/// Home (screen 1): what is playing (or "Continue"), Main and Liked cards,
/// quick Shuffle actions, a summary of the main playlist and "Your
/// playlists".
///
/// On a wide window the cards and the summary sit side by side.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _maxContentWidth = 1080.0;

  /// From this width the cards and the summary are side by side.
  static const _wideWidth = 760.0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    final theme = Theme.of(context);
    final syncError = vm.syncError;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PlayTier'),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            onPressed: vm.syncing || vm.loadingPlaylists ? null : vm.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: vm.syncing || vm.starting != null
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: RefreshIndicator(
        onRefresh: vm.refresh,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  sliver: SliverToBoxAdapter(child: _Header(vm)),
                ),
                if (syncError != null)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        syncError,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverToBoxAdapter(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final left = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _MainCards(vm),
                            const SizedBox(height: 16),
                            _QuickActions(vm),
                          ],
                        );
                        if (constraints.maxWidth < _wideWidth) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              left,
                              const SizedBox(height: 16),
                              _Summary(vm),
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: left),
                            const SizedBox(width: 24),
                            Expanded(child: _Summary(vm)),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      l10n.homeYourPlaylists,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                _PlaylistsGrid(vm),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows [message] in a snack bar, if there is one.
void _showError(BuildContext context, String? message) {
  if (message == null || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// What is playing now, in the palette's colors; "Continue" with the
/// last round started from PlayTier when nothing plays; nothing when
/// there is neither.
class _Header extends StatelessWidget {
  const _Header(this.home);

  final HomeViewModel home;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerViewModel>();
    final state = player.state;
    final l10n = context.l10n;

    if (state != null) {
      final from = player.contextName;
      return _HeaderCard(
        coverUrl: state.coverUrl,
        label: state.isPlaying ? l10n.nowPlaying : l10n.paused,
        title: state.trackName,
        subtitle: state.artistNames.join(', '),
        from: from,
        onTap: () => context.push(AppRoutes.nowPlaying),
        action: IconButton.filled(
          tooltip: state.isPlaying ? l10n.pause : l10n.playAction,
          iconSize: 32,
          onPressed: () async {
            final error = await player.togglePlayPause();
            if (context.mounted) _showError(context, error);
          },
          icon: Icon(state.isPlaying ? Icons.pause : Icons.play_arrow),
        ),
      );
    }

    final item = home.continueItem;
    if (item == null) return const SizedBox.shrink();
    return _HeaderCard(
      coverUrl: item.coverUrl,
      label: l10n.homeContinue,
      title: item.name,
      subtitle: item.artists,
      from: home.continueFrom,
      onTap: null,
      action: IconButton.filled(
        tooltip: l10n.homeContinue,
        iconSize: 32,
        onPressed: () async {
          final error = await home.resume();
          if (context.mounted) _showError(context, error);
        },
        icon: const Icon(Icons.play_arrow),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.coverUrl,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.from,
    required this.onTap,
    required this.action,
  });

  final String? coverUrl;
  final String label;
  final String title;
  final String subtitle;
  final String? from;
  final VoidCallback? onTap;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final from = this.from;
    final foreground = colors.onPrimaryContainer;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.primaryContainer, colors.tertiaryContainer],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CoverImage(coverUrl, size: 88),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label.toUpperCase(),
                        style: text.labelMedium?.copyWith(
                          color: foreground,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleLarge?.copyWith(color: foreground),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(color: foreground),
                      ),
                      if (from != null)
                        Text(
                          context.l10n.homeFrom(from),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: foreground),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                action,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The two large cards, side by side (symmetric layout).
class _MainCards extends StatelessWidget {
  const _MainCards(this.vm);

  final HomeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: PlaylistCard(
              large: true,
              artwork: CoverImage(vm.mainCoverUrl, size: double.infinity),
              title: vm.mainName,
              subtitle: l10n.trackCount(vm.trackCount),
              onTap: () => context.go(AppRoutes.mainPlaylist),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: PlaylistCard(
              large: true,
              artwork: switch (vm.likedCover) {
                final image? => Image(image: image, fit: BoxFit.cover),
                null => ColoredBox(
                  color: colorScheme.primaryContainer,
                  child: Icon(
                    Icons.favorite,
                    size: 64,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              },
              title: l10n.homeLiked,
              subtitle: l10n.homeLikedSubtitle(vm.likedCount),
              onTap: () => context.go(AppRoutes.liked),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shuffle the whole main playlist in one tap (FR-4.8), smart shuffle
/// included (FR-19).
class _QuickActions extends StatelessWidget {
  const _QuickActions(this.vm);

  final HomeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    Widget button(ShuffleMode mode, IconData icon, String label) {
      return FilledButton.tonalIcon(
        onPressed: vm.canShuffleMain
            ? () async {
                // Without the token: explained first, then the same
                // mode plays without suggestions (FR-19.4).
                if (mode.isSmart && !vm.canSmartShuffle) {
                  await showMissingApiDialog(
                    context,
                    kind: ApiKind.listenBrainz,
                    feature: l10n.smartShuffleFeature,
                  );
                }
                final error = await vm.shuffleMain(mode);
                if (context.mounted) _showError(context, error);
              }
            : null,
        icon: vm.starting == mode
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icon),
        label: Text(
          vm.starting == mode && mode.isSmart
              ? l10n.smartShuffleSearching
              : label,
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        button(ShuffleMode.normal, Icons.shuffle, l10n.shuffleNormal),
        button(ShuffleMode.byLevels, Icons.star, l10n.shuffleByLevels),
        button(
          ShuffleMode.smartSimple,
          Icons.auto_awesome_outlined,
          l10n.shuffleSmartSimple,
        ),
        button(ShuffleMode.smart, Icons.auto_awesome, l10n.shuffleSmart),
      ],
    );
  }
}

/// Tracks, length, top genres and top artists of the main playlist, from
/// the local copy (0 Spotify calls).
class _Summary extends StatelessWidget {
  const _Summary(this.vm);

  final HomeViewModel vm;

  static String _hours(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    return hours > 0 ? '$hours h $minutes min' : '$minutes min';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    if (!vm.tracksLoaded) return const _SummarySkeleton();
    if (vm.trackCount == 0) return const SizedBox.shrink();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.homeSummaryTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              l10n.playlistHeaderSubtitle(
                vm.trackCount,
                _hours(vm.totalDuration),
              ),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (vm.topGenres.isNotEmpty) ...[
              const SizedBox(height: 16),
              _TopRow(
                title: l10n.homeTopGenres,
                items: vm.topGenres,
                onOpen: (item) => context.go(AppRoutes.genrePlaylist(item.id)),
              ),
            ],
            if (vm.topArtists.isNotEmpty) ...[
              const SizedBox(height: 16),
              _TopRow(
                title: l10n.homeTopArtists,
                items: vm.topArtists,
                onOpen: (item) => context.go(AppRoutes.artistPlaylist(item.id)),
                withCover: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({
    required this.title,
    required this.items,
    required this.onOpen,
    this.withCover = false,
  });

  final String title;
  final List<VirtualPlaylist> items;
  final void Function(VirtualPlaylist item) onOpen;
  final bool withCover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in items)
              ActionChip(
                avatar: withCover
                    ? CoverMosaic(
                        item.coverUrls.take(1).toList(),
                        size: 24,
                        borderRadius: 12,
                      )
                    : null,
                label: Text('${item.name} · ${item.trackCount}'),
                tooltip: '${item.name}: ${l10n.trackCount(item.trackCount)}',
                onPressed: () => onOpen(item),
              ),
          ],
        ),
      ],
    );
  }
}

/// The summary card while the local tracks load.
class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    Widget chips() => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final width in const [72.0, 96.0, 64.0, 88.0, 70.0])
          SkeletonBox(width: width, height: 32, radius: 8),
      ],
    );

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Skeleton(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonLine(widthFactor: 0.5, height: 18),
              const SizedBox(height: 8),
              const SkeletonLine(widthFactor: 0.35, height: 12),
              const SizedBox(height: 20),
              chips(),
              const SizedBox(height: 16),
              chips(),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaylistsGrid extends StatelessWidget {
  const _PlaylistsGrid(this.vm);

  final HomeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final playlists = vm.playlists;
    final error = vm.playlistsError;

    if (playlists.isEmpty && vm.loadingPlaylists) {
      return const SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        sliver: SkeletonCardGrid(count: 4),
      );
    }

    if (playlists.isEmpty) {
      final Widget child = error != null
          ? ErrorView(message: error, onRetry: vm.loadPlaylists)
          : EmptyState(
              icon: Icons.library_music,
              message: context.l10n.homeEmptyPlaylists,
            );
      return SliverPadding(
        padding: const EdgeInsets.all(8),
        sliver: SliverToBoxAdapter(child: Center(child: child)),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: CardGrid(
        itemCount: playlists.length,
        itemBuilder: (context, index) {
          final playlist = playlists[index];
          return PlaylistCard(
            artwork: CoverImage(playlist.coverUrl, size: double.infinity),
            title: playlist.name,
            subtitle: _subtitle(context.l10n, playlist),
            onTap: () => context.go(AppRoutes.playlist(playlist.id)),
          );
        },
      ),
    );
  }

  static String _subtitle(AppLocalizations l10n, PlaylistSummary playlist) {
    final kind = playlist.type == PlaylistType.permanent
        ? 'PlayTier'
        : 'Spotify';
    return playlist.trackCount > 0
        ? '$kind · ${l10n.trackCount(playlist.trackCount)}'
        : kind;
  }
}
