import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../shared/widgets/card_grid.dart';
import '../../shared/widgets/cover_mosaic.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_view.dart';
import '../../shared/widgets/playlist_card.dart';
import 'browse_view_model.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/skeleton.dart';

/// Content shown by [BrowseScreen].
enum BrowseKind { genres, artists }

/// Genres and Artists tabs: search bar on top, then a symmetric grid of
/// virtual playlist cards (name, track count, cover mosaic).
///
/// Needs a [BrowseViewModel] above it (created by the route).
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key, required this.kind, this.onOpen});

  final BrowseKind kind;

  /// Called when a card is tapped (opens the virtual playlist).
  final void Function(BrowseItem item)? onOpen;

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  static const _maxContentWidth = 960.0;

  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BrowseViewModel>();
    final l10n = context.l10n;
    final genres = widget.kind == BrowseKind.genres;
    final (title, hint, icon) = genres
        ? (l10n.navGenres, l10n.browseSearchGenres, Icons.category)
        : (l10n.navArtists, l10n.browseSearchArtists, Icons.person);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverToBoxAdapter(
                  child: SearchBar(
                    controller: _searchController,
                    hintText: hint,
                    leading: const Icon(Icons.search),
                    onChanged: vm.setQuery,
                    trailing: [
                      if (vm.query.isNotEmpty)
                        IconButton(
                          tooltip: l10n.commonClear,
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            vm.setQuery('');
                          },
                        ),
                    ],
                  ),
                ),
              ),
              _content(vm, l10n, icon),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(BrowseViewModel vm, AppLocalizations l10n, IconData icon) {
    if (vm.loading) {
      return const SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        sliver: SkeletonCardGrid(),
      );
    }
    final message = _message(vm, l10n, icon);
    if (message != null) {
      return SliverPadding(
        padding: const EdgeInsets.all(24),
        sliver: SliverToBoxAdapter(child: Center(child: message)),
      );
    }

    final items = vm.items;
    final onOpen = widget.onOpen;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: CardGrid(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return PlaylistCard(
            artwork: CoverMosaic(
              item.coverUrls,
              size: double.infinity,
              borderRadius: 0,
            ),
            title: item.name,
            subtitle: l10n.trackCount(item.trackCount),
            onTap: onOpen == null ? null : () => onOpen(item),
          );
        },
      ),
    );
  }

  /// Loading, error or empty message; null when the grid has items.
  Widget? _message(BrowseViewModel vm, AppLocalizations l10n, IconData icon) {
    final genres = widget.kind == BrowseKind.genres;
    final error = vm.errorMessage;
    if (error != null) return ErrorView(message: error);
    if (vm.totalCount == 0) {
      return EmptyState(
        icon: icon,
        message: genres ? l10n.browseNoGenres : l10n.browseNoArtists,
      );
    }
    if (vm.items.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        message: genres
            ? l10n.browseNoGenresMatch(vm.query.trim())
            : l10n.browseNoArtistsMatch(vm.query.trim()),
      );
    }
    return null;
  }
}
