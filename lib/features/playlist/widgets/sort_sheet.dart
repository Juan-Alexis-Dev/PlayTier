import 'package:material_ui/material_ui.dart';

import '../../../domain/models/sort_option.dart';
import '../../../l10n/l10n.dart';

/// "Sort by" menu (FR-5.4). Tapping the selected field again reverses the
/// direction. A null option means the playlist's own order.
class SortSheet extends StatelessWidget {
  const SortSheet({super.key, required this.current, required this.onSelected});

  final SortOption? current;
  final ValueChanged<SortOption?> onSelected;

  static Future<void> show(
    BuildContext context, {
    required SortOption? current,
    required ValueChanged<SortOption?> onSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SortSheet(current: current, onSelected: onSelected),
    );
  }

  /// Display name of each field (also used by `ActiveFiltersBar`).
  static String label(AppLocalizations l10n, SortField field) =>
      switch (field) {
        SortField.dateAdded => l10n.sortDateAdded,
        SortField.title => l10n.sortTitle,
        SortField.artist => l10n.sortArtist,
        SortField.album => l10n.sortAlbum,
        SortField.duration => l10n.sortDuration,
        SortField.likeLevel => l10n.likeLevel,
      };

  /// First direction when a field is picked: newest and highest first.
  static SortDirection _firstDirection(SortField field) =>
      field == SortField.dateAdded || field == SortField.likeLevel
      ? SortDirection.descending
      : SortDirection.ascending;

  void _select(BuildContext context, SortOption? option) {
    onSelected(option);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final current = this.current;
    final l10n = context.l10n;

    return ListView(
      shrinkWrap: true,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            l10n.sortBy,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        ListTile(
          title: Text(l10n.playlistOrder),
          trailing: current == null ? const Icon(Icons.check) : null,
          selected: current == null,
          onTap: () => _select(context, null),
        ),
        for (final field in SortField.values)
          ListTile(
            title: Text(label(l10n, field)),
            selected: current?.field == field,
            trailing: current?.field == field
                ? Icon(
                    current!.isAscending
                        ? Icons.arrow_upward
                        : Icons.arrow_downward,
                  )
                : null,
            onTap: () => _select(
              context,
              current?.field == field
                  ? current!.reversed
                  : SortOption(field, _firstDirection(field)),
            ),
          ),
      ],
    );
  }
}
