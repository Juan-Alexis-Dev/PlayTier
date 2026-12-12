import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/search_result.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/error_view.dart';
import '../../playlist/widgets/track_tile.dart';
import '../search_view_model.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/skeleton.dart';

/// Search bar and result list with an "Add" button per track.
///
/// Shared by the Search & Discover tab and the "Add music" screen of a
/// playlist. Needs a [SearchViewModel] above it.
class SearchPanel extends StatefulWidget {
  const SearchPanel({super.key, this.autofocus = false, this.idle});

  /// Opens the keyboard on the search bar (the "Add music" screen).
  final bool autofocus;

  /// Shown instead of the search hint while the search bar is empty
  /// (the Discover cards in the Search & Discover tab).
  final Widget? idle;

  @override
  State<SearchPanel> createState() => _SearchPanelState();
}

class _SearchPanelState extends State<SearchPanel> {
  static const _maxContentWidth = 960.0;

  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _add(SearchViewModel vm, SearchResult item) async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await vm.add(item);
    if (!mounted) return;
    final target = vm.targetName;
    final l10n = context.l10n;
    final added = target == null
        ? l10n.searchAddedToMain(item.track.name)
        : l10n.searchAddedTo(item.track.name, target);
    messenger.showSnackBar(SnackBar(content: Text(error ?? added)));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SearchViewModel>();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: SearchBar(
                  controller: _searchController,
                  autoFocus: widget.autofocus,
                  hintText: context.l10n.searchHint,
                  leading: const Icon(Icons.search),
                  textInputAction: TextInputAction.search,
                  onChanged: vm.setQuery,
                  onSubmitted: (_) => vm.submit(),
                  trailing: [
                    if (vm.query.isNotEmpty)
                      IconButton(
                        tooltip: context.l10n.commonClear,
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
            ..._content(vm),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(SearchViewModel vm) {
    final idle = widget.idle;
    if (idle != null && vm.query.trim().isEmpty) {
      return [SliverToBoxAdapter(child: idle)];
    }

    final message = _message(vm);
    if (message != null) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(24),
          sliver: SliverToBoxAdapter(child: Center(child: message)),
        ),
      ];
    }

    final results = vm.results;
    return [
      SliverList.builder(
        itemCount: results.length,
        itemBuilder: (context, index) {
          final item = results[index];
          return TrackTile(
            track: item.track,
            artists: item.artistNames.join(', '),
            action: _AddButton(
              done: vm.isDone(item),
              doneTooltip: vm.hasTarget
                  ? context.l10n.searchInThisPlaylist
                  : context.l10n.searchInMainPlaylist,
              addTooltip: vm.hasTarget
                  ? context.l10n.searchAddToThis
                  : context.l10n.searchAddToMain,
              adding: vm.isAdding(item.track.id),
              onAdd: () => _add(vm, item),
            ),
          );
        },
      ),
      if (vm.hasMore)
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: vm.loadingMore
                  ? const CircularProgressIndicator()
                  : TextButton(
                      onPressed: vm.loadMore,
                      child: Text(context.l10n.searchLoadMore),
                    ),
            ),
          ),
        ),
    ];
  }

  /// Hint, loading, error or "no results"; null when there are results.
  Widget? _message(SearchViewModel vm) {
    final error = vm.errorMessage;
    if (vm.query.trim().isEmpty) {
      return EmptyState(
        icon: Icons.search,
        message: vm.hasTarget
            ? context.l10n.searchHintTarget
            : context.l10n.searchHintMain,
      );
    }
    if (!vm.canSearch) {
      return EmptyState(
        icon: Icons.search,
        message: context.l10n.searchTypeMore(SearchViewModel.minQueryLength),
      );
    }
    if (vm.loading) return const SkeletonTrackList(count: 6);
    if (error != null) return ErrorView(message: error, onRetry: vm.submit);
    if (vm.hasSearched && vm.results.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        message: context.l10n.searchNoResults(vm.query.trim()),
      );
    }
    // Typing, waiting for the debounce: nothing to show yet.
    if (vm.results.isEmpty) return const SizedBox.shrink();
    return null;
  }
}

/// "Add" button of a result: a check when there is nothing left to add,
/// a spinner while adding.
class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.done,
    required this.doneTooltip,
    required this.addTooltip,
    required this.adding,
    required this.onAdd,
  });

  final bool done;
  final String doneTooltip;
  final String addTooltip;
  final bool adding;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    if (done) {
      return Tooltip(
        message: doneTooltip,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(
            Icons.check_circle,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }
    if (adding) {
      return const SizedBox.square(
        dimension: 48,
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return IconButton(
      tooltip: addTooltip,
      icon: const Icon(Icons.add_circle_outline),
      onPressed: onAdd,
    );
  }
}
