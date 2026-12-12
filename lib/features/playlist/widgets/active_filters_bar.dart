import 'package:material_ui/material_ui.dart';

import '../../../domain/models/filter_criteria.dart';
import '../../../domain/models/sort_option.dart';
import 'sort_sheet.dart';
import '../../../l10n/l10n.dart';

/// Shown under the action row while filters or a custom order are active:
/// "N of M tracks", plus chips to edit or clear them.
class ActiveFiltersBar extends StatelessWidget {
  const ActiveFiltersBar({
    super.key,
    required this.criteria,
    required this.sort,
    required this.shown,
    required this.total,
    required this.onEditFilters,
    required this.onClearFilters,
    required this.onClearSort,
    required this.onCreatePlaylist,
  });

  final FilterCriteria criteria;
  final SortOption? sort;
  final int shown;
  final int total;
  final VoidCallback onEditFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onClearSort;

  /// Opens the preview with the visible tracks (FR-5.5, FR-8).
  final VoidCallback? onCreatePlaylist;

  @override
  Widget build(BuildContext context) {
    final sort = this.sort;
    final count = criteria.activeCount;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l10n.filtersShownOfTotal(shown, total)),
          if (criteria.isNotEmpty)
            InputChip(
              avatar: const Icon(Icons.filter_list, size: 18),
              label: Text(l10n.filtersCount(count)),
              onPressed: onEditFilters,
              onDeleted: onClearFilters,
              deleteButtonTooltipMessage: l10n.clearFilters,
            ),
          if (sort != null)
            InputChip(
              avatar: Icon(
                sort.isAscending ? Icons.arrow_upward : Icons.arrow_downward,
                size: 18,
              ),
              label: Text(SortSheet.label(l10n, sort.field)),
              onDeleted: onClearSort,
              deleteButtonTooltipMessage: l10n.playlistOrder,
            ),
          ActionChip(
            avatar: const Icon(Icons.playlist_add, size: 18),
            label: Text(l10n.createPlaylist),
            onPressed: onCreatePlaylist,
          ),
        ],
      ),
    );
  }
}
