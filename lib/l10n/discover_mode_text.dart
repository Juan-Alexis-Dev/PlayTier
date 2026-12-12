import '../domain/models/discover_mode.dart';
import 'app_localizations.dart';

/// Translated title and description of each Discover mode.
///
/// The domain enum keeps the English texts; the UI and the playlist
/// names use these.
extension DiscoverModeText on DiscoverMode {
  String titleIn(AppLocalizations l10n) => switch (this) {
    DiscoverMode.fromArtists => l10n.discoverFromArtistsTitle,
    DiscoverMode.fromGenres => l10n.discoverFromGenresTitle,
    DiscoverMode.youCouldLike => l10n.discoverYouCouldLikeTitle,
    DiscoverMode.toTry => l10n.discoverToTryTitle,
    DiscoverMode.custom => l10n.discoverCustomTitle,
  };

  String descriptionIn(AppLocalizations l10n) => switch (this) {
    DiscoverMode.fromArtists => l10n.discoverFromArtistsDescription,
    DiscoverMode.fromGenres => l10n.discoverFromGenresDescription,
    DiscoverMode.youCouldLike => l10n.discoverYouCouldLikeDescription,
    DiscoverMode.toTry => l10n.discoverToTryDescription,
    DiscoverMode.custom => l10n.discoverCustomDescription,
  };
}
