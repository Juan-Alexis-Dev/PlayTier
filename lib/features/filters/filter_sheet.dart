import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/engines/facet_counter.dart';
import '../../domain/models/filter_criteria.dart';
import 'filter_view_model.dart';
import '../../l10n/l10n.dart';

/// Multi-filter panel (FR-5). Open it with [FilterSheet.show]; it returns
/// the chosen [FilterCriteria], or null if the user closed it.
///
/// The search field on top finds genres, artists and albums at once
/// (FR-5.7); while it has text, only the matching values are shown,
/// grouped by type.
class FilterSheet extends StatelessWidget {
  const FilterSheet({super.key});

  /// Shows the sheet for [viewModel] and returns the applied criteria.
  static Future<FilterCriteria?> show(
    BuildContext context,
    FilterViewModel Function() viewModel,
  ) {
    return showModalBottomSheet<FilterCriteria>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ChangeNotifierProvider(
        create: (_) => viewModel(),
        child: const FilterSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FilterViewModel>();
    final criteria = vm.criteria;
    final searching = vm.isSearching;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.4,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(l10n.filtersTitle, style: theme.textTheme.titleLarge),
                const Spacer(),
                TextButton(
                  onPressed: criteria.isEmpty ? null : vm.clear,
                  child: Text(l10n.commonClear),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: _SearchField(onChanged: vm.setQuery),
          ),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                if (vm.shownGenres.isNotEmpty)
                  _Section(
                    title: l10n.navGenres,
                    child: _FacetChips(
                      facets: vm.shownGenres,
                      selected: criteria.genres,
                      label: (genre) => genre,
                      onToggle: vm.toggleGenre,
                      collapsible: !searching,
                    ),
                  ),
                if (vm.shownArtists.isNotEmpty)
                  _Section(
                    title: l10n.navArtists,
                    child: _FacetChips(
                      facets: vm.shownArtists,
                      selected: criteria.artistIds,
                      label: (id) => vm.artistNames[id] ?? id,
                      onToggle: vm.toggleArtist,
                      collapsible: !searching,
                    ),
                  ),
                if (vm.shownAlbums.isNotEmpty)
                  _Section(
                    title: l10n.filtersAlbums,
                    child: _FacetChips(
                      facets: vm.shownAlbums,
                      selected: criteria.albumIds,
                      label: (id) => vm.albumNames[id] ?? id,
                      onToggle: vm.toggleAlbum,
                      collapsible: !searching,
                    ),
                  ),
                if (searching &&
                    vm.shownGenres.isEmpty &&
                    vm.shownArtists.isEmpty &&
                    vm.shownAlbums.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Text(
                      l10n.filtersNoMatchQuery(vm.query.trim()),
                      textAlign: TextAlign.center,
                    ),
                  ),
                // While searching, only the matching values are shown.
                if (!searching) ...[
                  _Section(
                    title: l10n.likeLevel,
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (var level = 1; level <= 5; level++)
                          FilterChip(
                            label: Text('$level'),
                            avatar: const Icon(Icons.star, size: 18),
                            selected: criteria.levels.contains(level),
                            onSelected: (_) => vm.toggleLevel(level),
                          ),
                      ],
                    ),
                  ),
                  if (vm.minYear != null && vm.minYear! < vm.maxYear!)
                    _Section(
                      title: l10n.filtersReleaseYear,
                      child: _YearRange(vm: vm),
                    ),
                  _Section(
                    title: l10n.sortDateAdded,
                    child: _AddedRange(vm: vm),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: vm.matchCount == 0
                      ? null
                      : () => Navigator.pop(context, criteria),
                  child: Text(
                    vm.matchCount == 0
                        ? l10n.filtersNoTracks
                        : l10n.filtersShowTracks(vm.matchCount),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

/// Search field of the sheet, with a button to clear it.
class _SearchField extends StatefulWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: (text) {
        setState(() {}); // Shows or hides the clear button.
        widget.onChanged(text);
      },
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search),
        hintText: context.l10n.filtersSearchHint,
        border: const OutlineInputBorder(),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: context.l10n.filtersClearSearch,
                icon: const Icon(Icons.close),
                onPressed: () {
                  _controller.clear();
                  setState(() {});
                  widget.onChanged('');
                },
              ),
      ),
    );
  }
}

/// Chips for one filter type. Shows the most frequent values first and
/// hides the rest behind "Show all", unless [collapsible] is false (search
/// results show every match).
class _FacetChips extends StatefulWidget {
  const _FacetChips({
    required this.facets,
    required this.selected,
    required this.label,
    required this.onToggle,
    this.collapsible = true,
  });

  final List<FacetCount> facets;
  final Set<String> selected;
  final String Function(String value) label;
  final void Function(String value) onToggle;
  final bool collapsible;

  @override
  State<_FacetChips> createState() => _FacetChipsState();
}

class _FacetChipsState extends State<_FacetChips> {
  static const _collapsedCount = 15;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final facets = widget.facets;
    final canCollapse = widget.collapsible && facets.length > _collapsedCount;
    final visible = _expanded || !canCollapse
        ? facets
        : [
            ...facets.take(_collapsedCount),
            // Keep selected values visible even when collapsed.
            ...facets
                .skip(_collapsedCount)
                .where((f) => widget.selected.contains(f.value)),
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final facet in visible)
              FilterChip(
                label: Text('${widget.label(facet.value)} (${facet.count})'),
                selected: widget.selected.contains(facet.value),
                onSelected: (_) => widget.onToggle(facet.value),
              ),
          ],
        ),
        if (canCollapse)
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(
              _expanded
                  ? context.l10n.filtersShowLess
                  : context.l10n.filtersShowAll(facets.length),
            ),
          ),
      ],
    );
  }
}

class _YearRange extends StatelessWidget {
  const _YearRange({required this.vm});

  final FilterViewModel vm;

  @override
  Widget build(BuildContext context) {
    final min = vm.minYear!;
    final max = vm.maxYear!;
    final from = vm.criteria.yearFrom ?? min;
    final to = vm.criteria.yearTo ?? max;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          vm.criteria.hasYearRange
              ? '$from – $to'
              : context.l10n.filtersAnyYear,
        ),
        RangeSlider(
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          values: RangeValues(from.toDouble(), to.toDouble()),
          labels: RangeLabels('$from', '$to'),
          onChanged: (values) =>
              vm.setYearRange(values.start.round(), values.end.round()),
        ),
      ],
    );
  }
}

class _AddedRange extends StatelessWidget {
  const _AddedRange({required this.vm});

  final FilterViewModel vm;

  static String _format(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final from = vm.criteria.addedFrom;
    final to = vm.criteria.addedTo;

    return Row(
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range),
          label: Text(
            from == null || to == null
                ? context.l10n.filtersAnyTime
                : '${_format(from)} – ${_format(to)}',
          ),
          onPressed: () async {
            final now = DateTime.now();
            final range = await showDateRangePicker(
              context: context,
              firstDate: DateTime(2008),
              lastDate: now,
              // Date-only values: `to` is stored as the end of the day,
              // which can be later than `lastDate`.
              initialDateRange: from == null || to == null
                  ? null
                  : DateTimeRange(
                      start: DateTime(from.year, from.month, from.day),
                      end: DateTime(to.year, to.month, to.day),
                    ),
            );
            if (range != null) vm.setAddedRange(range.start, range.end);
          },
        ),
        if (vm.criteria.hasAddedRange)
          IconButton(
            tooltip: context.l10n.filtersClearDateAdded,
            icon: const Icon(Icons.close),
            onPressed: () => vm.setAddedRange(null, null),
          ),
      ],
    );
  }
}
