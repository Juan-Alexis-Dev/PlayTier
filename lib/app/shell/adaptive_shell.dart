import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/player/mini_player.dart';
import '../../l10n/l10n.dart';
import '../../features/smart/smart_notices.dart';

/// Hosts the 5 tabs: bottom bar on narrow screens, navigation rail on wide
/// ones, plus the [MiniPlayer] (above the bar on phones, along the bottom
/// on desktop).
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// Width from which the navigation rail is used (Material "medium").
  static const _railBreakpoint = 600.0;

  /// The 5 tabs, with labels in the app's language.
  static List<({IconData icon, IconData selected, String label})> _destinations(
    AppLocalizations l10n,
  ) => [
    (icon: Icons.home_outlined, selected: Icons.home, label: l10n.navHome),
    (
      icon: Icons.search_outlined,
      selected: Icons.search,
      label: l10n.navSearch,
    ),
    (
      icon: Icons.category_outlined,
      selected: Icons.category,
      label: l10n.navGenres,
    ),
    (
      icon: Icons.person_outline,
      selected: Icons.person,
      label: l10n.navArtists,
    ),
    (
      icon: Icons.settings_outlined,
      selected: Icons.settings,
      label: l10n.navSettings,
    ),
  ];

  void _onSelect(int index) {
    // Tapping the current tab again goes back to its first page.
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final useRail = MediaQuery.sizeOf(context).width >= _railBreakpoint;
    final index = navigationShell.currentIndex;
    final destinations = _destinations(context.l10n);

    // One notice listener for both layouts: resizing the window does not
    // start it again.
    return SmartNotices(child: _layout(useRail, index, destinations));
  }

  Widget _layout(
    bool useRail,
    int index,
    List<({IconData icon, IconData selected, String label})> destinations,
  ) {
    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: _onSelect,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selected),
                    label: Text(d.label),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: navigationShell),
          ],
        ),
        bottomNavigationBar: const MiniPlayer(),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBar(
            selectedIndex: index,
            onDestinationSelected: _onSelect,
            destinations: [
              for (final d in destinations)
                NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selected),
                  label: d.label,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
