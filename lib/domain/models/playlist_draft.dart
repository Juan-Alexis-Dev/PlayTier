import 'smart_rule.dart';
import 'track.dart';

/// A playlist not created yet: what the preview screen shows (FR-8.1).
///
/// Immutable. Tracks keep their order; the cover is a mosaic of the first
/// tracks' covers ([coverUrls]).
class PlaylistDraft {
  const PlaylistDraft({
    required this.name,
    required this.tracks,
    this.artistNames = const {},
    this.rule,
  });

  /// Provisional name (editable in the preview).
  final String name;
  final List<Track> tracks;

  /// Artist id → name for artists that may not be in the local database
  /// (Discover results, FR-10). Empty for drafts built from the library.
  final Map<String, String> artistNames;

  /// Where the tracks came from, when they came from the main playlist's
  /// views and filters: saved Permanent, it can become a smart playlist
  /// (FR-8.3). Null for Discover and Spotify playlists.
  final SmartRule? rule;

  /// Up to 4 different cover URLs, in track order, for the mosaic.
  List<String> get coverUrls =>
      tracks.map((t) => t.coverUrl).nonNulls.toSet().take(4).toList();

  Duration get totalDuration =>
      tracks.fold(Duration.zero, (sum, track) => sum + track.duration);

  PlaylistDraft copyWith({
    String? name,
    List<Track>? tracks,
    Map<String, String>? artistNames,
    SmartRule? rule,
  }) {
    return PlaylistDraft(
      name: name ?? this.name,
      tracks: tracks ?? this.tracks,
      artistNames: artistNames ?? this.artistNames,
      rule: rule ?? this.rule,
    );
  }
}
