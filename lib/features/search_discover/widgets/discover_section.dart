import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/router.dart';
import '../../../domain/models/api_kind.dart';
import '../../../domain/models/discover_mode.dart';
import '../../api_keys/missing_api_dialog.dart';
import '../discover_view_model.dart';
import 'discover_card.dart';
import 'parameter_chips_input.dart';

/// "Want new music? Try these:", the own-parameters input and the 2×2
/// grid of Discover cards.
///
/// Shown in the Search & Discover tab while the search bar is empty.
/// Needs a [DiscoverViewModel] above it.
class DiscoverSection extends StatelessWidget {
  const DiscoverSection({super.key});

  Future<void> _run(BuildContext context, DiscoverMode mode) async {
    final vm = context.read<DiscoverViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final draft = await vm.run(mode);
    if (!context.mounted) return;

    if (draft != null) {
      await context.push(AppRoutes.searchPreview, extra: draft);
      return;
    }
    final error = vm.errorMessage;
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  /// Without the ListenBrainz token: explains it and opens its screen.
  Future<void> _askForToken(BuildContext context) async {
    final vm = context.read<DiscoverViewModel>();
    await showMissingApiDialog(
      context,
      kind: ApiKind.listenBrainz,
      feature: 'Discover',
    );
    if (context.mounted) vm.refreshAvailability();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DiscoverViewModel>();
    final theme = Theme.of(context);
    final available = vm.isAvailable;

    // Without the token the cards stay visible: tapping one says what is
    // missing and how to add it.
    Widget card(DiscoverMode mode) => DiscoverCard(
          mode: mode,
          loading: vm.running == mode,
          comingSoon: !vm.isReady(mode),
          waitLeft: vm.cooldownLeft(mode),
          onTap: !available && vm.isReady(mode)
              ? () => _askForToken(context)
              : vm.canRun(mode)
                  ? () => _run(context, mode)
                  : null,
        );

    // Two rows of two cards with the same height (symmetric grid).
    Widget row(DiscoverMode a, DiscoverMode b) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: card(a)),
              const SizedBox(width: 8),
              Expanded(child: card(b)),
            ],
          ),
        );

    const modes = DiscoverViewModel.cardModes;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Want new music? Try these:', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          if (!available) ...[
            _MissingTokenBanner(onAdd: () => _askForToken(context)),
            const SizedBox(height: 12),
          ],
          ParameterChipsInput(
            onRun: () => _run(context, DiscoverMode.custom),
          ),
          const SizedBox(height: 8),
          row(modes[0], modes[1]),
          const SizedBox(height: 8),
          row(modes[2], modes[3]),
        ],
      ),
    );
  }
}
/// Discover is off: says why, with a button to add the token.
class _MissingTokenBanner extends StatelessWidget {
  const _MissingTokenBanner({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.secondaryContainer,
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(Icons.key_off, color: colors.onSecondaryContainer),
        title: Text(
          'Discover needs a free ListenBrainz token.',
          style: TextStyle(color: colors.onSecondaryContainer),
        ),
        subtitle: Text(
          'Search and every other feature work without it.',
          style: TextStyle(color: colors.onSecondaryContainer),
        ),
        trailing: TextButton(onPressed: onAdd, child: const Text('Add')),
      ),
    );
  }
}
