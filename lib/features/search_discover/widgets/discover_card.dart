import 'package:material_ui/material_ui.dart';

import '../../../domain/models/discover_mode.dart';
import '../../../l10n/l10n.dart';
import '../../../l10n/discover_mode_text.dart';

/// One Discover option: icon, title and description (FR-10).
///
/// Disabled when [onTap] is null; [comingSoon] replaces the description
/// with "Coming soon", and [waitLeft] with "Try again in N s" (cooldown,
/// FR-10.10). Shows a spinner while [loading].
class DiscoverCard extends StatelessWidget {
  const DiscoverCard({
    super.key,
    required this.mode,
    required this.onTap,
    this.loading = false,
    this.comingSoon = false,
    this.waitLeft,
  });

  final DiscoverMode mode;
  final VoidCallback? onTap;
  final bool loading;
  final bool comingSoon;
  final Duration? waitLeft;

  /// Text shown under the title during a cooldown.
  static String waitText(AppLocalizations l10n, Duration left) =>
      l10n.discoverWait(left.inSeconds);

  static IconData iconOf(DiscoverMode mode) => switch (mode) {
    DiscoverMode.fromArtists => Icons.person_search,
    DiscoverMode.fromGenres => Icons.category,
    DiscoverMode.youCouldLike => Icons.favorite_border,
    DiscoverMode.toTry => Icons.explore,
    DiscoverMode.custom => Icons.tune,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = onTap != null;
    final foreground = enabled ? colors.onSurface : colors.onSurfaceVariant;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 32,
                child: loading
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      )
                    : Icon(
                        iconOf(mode),
                        size: 28,
                        color: enabled ? colors.primary : foreground,
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                mode.titleIn(context.l10n),
                style: theme.textTheme.titleMedium?.copyWith(color: foreground),
              ),
              const SizedBox(height: 4),
              Text(
                switch ((comingSoon, waitLeft)) {
                  _ when loading => context.l10n.discoverSearching,
                  (true, _) => context.l10n.discoverComingSoon,
                  (_, final Duration left) => waitText(context.l10n, left),
                  _ => mode.descriptionIn(context.l10n),
                },
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
