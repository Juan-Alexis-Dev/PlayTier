import 'package:material_ui/material_ui.dart';

import 'discover_view_model.dart';
import 'search_view_model.dart';
import 'widgets/discover_section.dart';
import 'widgets/search_panel.dart';
import '../../l10n/l10n.dart';

import 'package:provider/provider.dart';

/// Search & Discover tab: Spotify search with an "Add" button per result
/// (FR-9) and, while the search bar is empty, the Discover cards (FR-10).
///
/// Needs a [SearchViewModel] and a [DiscoverViewModel] above it (created
/// by the route).
class SearchDiscoverScreen extends StatelessWidget {
  const SearchDiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // A Discover mode takes a few seconds: a bar under the title too.
    final discovering = context.watch<DiscoverViewModel?>()?.busy ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.searchDiscoverTitle),
        bottom: discovering
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: const SearchPanel(idle: DiscoverSection()),
    );
  }
}
