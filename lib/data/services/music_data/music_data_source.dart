/// A tag/genre with its relative weight (highest first).
typedef MusicTag = ({String name, int count});

/// A track: only what is needed to match it on Spotify.
typedef MusicTrack = ({String name, String artist});

/// A similar artist with its similarity to the source (0.0–1.0).
typedef SimilarArtist = ({String name, double match});

/// Description, tags and a page with more about a track.
typedef TrackInfo = ({String? summary, List<String> tags, String? url});

/// Biography, tags and a page with more about an artist.
typedef ArtistInfo = ({String? bio, List<String> tags, String? url});

/// Music data used by genre enrichment, Discover, the own parameters and
/// the About sheet.
///
/// Implemented by `OpenMusicService` (MusicBrainz, ListenBrainz and
/// Wikipedia, free; since v0.8 it replaced Last.fm, whose API keys need a
/// Pro account since 2026-12-01). Every list
/// keeps the source's order (rank or match, best first). Methods return
/// empty lists or null when the source does not know the artist/track.
abstract interface class MusicDataSource {
  /// Top tags of an artist, highest weight first.
  Future<List<MusicTag>> getArtistTopTags(String artistName);

  /// Tags similar to [tag]. May be empty.
  Future<List<String>> getSimilarTags(String tag);

  /// Most popular tracks of an artist.
  Future<List<MusicTrack>> getArtistTopTracks(
    String artistName, {
    int limit = 50,
  });

  /// Most popular tracks of a tag/genre.
  Future<List<MusicTrack>> getTagTopTracks(String tag, {int limit = 50});

  /// Artists similar to [artistName], most similar first.
  Future<List<SimilarArtist>> getSimilarArtists(
    String artistName, {
    int limit = 50,
  });

  /// Tracks similar to a track, most similar first.
  Future<List<MusicTrack>> getSimilarTracks(
    String artistName,
    String trackName, {
    int limit = 50,
  });

  /// Global top tracks.
  Future<List<MusicTrack>> getChartTopTracks({int limit = 50});

  /// Global top artist names.
  Future<List<String>> getChartTopArtists({int limit = 50});

  /// Popular tag/genre names.
  Future<List<String>> getChartTopTags({int limit = 50});

  /// Artist names that match [query], best match first.
  Future<List<String>> searchArtists(String query, {int limit = 8});

  /// Description of a track, or null when unknown.
  Future<TrackInfo?> getTrackInfo(String artistName, String trackName);

  /// Biography of an artist, or null when unknown.
  Future<ArtistInfo?> getArtistInfo(String artistName);
}
