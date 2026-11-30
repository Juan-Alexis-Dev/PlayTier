/// What the About sheet shows for a track (FR-14).
///
/// Immutable. Descriptions come from Last.fm; [genres] from the library
/// (genre enrichment) or, for tracks outside it, from Last.fm tags;
/// [releaseDate] from the library. Any field may be missing.
class TrackAbout {
  const TrackAbout({
    this.trackDescription,
    this.artistName,
    this.artistBio,
    this.genres = const [],
    this.releaseDate,
    this.lastFmUrl,
  });

  /// Nothing found anywhere.
  static const empty = TrackAbout();

  /// Plain-text wiki summary of the track (`track.getInfo`).
  final String? trackDescription;

  /// Artist the bio belongs to (the track's main artist).
  final String? artistName;

  /// Plain-text biography summary of [artistName] (`artist.getInfo`).
  final String? artistBio;

  /// Lower-case genre names, best first.
  final List<String> genres;

  /// `YYYY`, `YYYY-MM` or `YYYY-MM-DD`, as Spotify returns it.
  final String? releaseDate;

  /// Last.fm page of the track (or of the artist), for the attribution.
  final String? lastFmUrl;

  /// True when Last.fm had a description of the track or the artist.
  bool get hasDescription => trackDescription != null || artistBio != null;

  TrackAbout copyWith({
    String? trackDescription,
    String? artistName,
    String? artistBio,
    List<String>? genres,
    String? releaseDate,
    String? lastFmUrl,
  }) {
    return TrackAbout(
      trackDescription: trackDescription ?? this.trackDescription,
      artistName: artistName ?? this.artistName,
      artistBio: artistBio ?? this.artistBio,
      genres: genres ?? this.genres,
      releaseDate: releaseDate ?? this.releaseDate,
      lastFmUrl: lastFmUrl ?? this.lastFmUrl,
    );
  }

  @override
  String toString() => 'TrackAbout(artist: $artistName, genres: $genres, '
      'track text: ${trackDescription != null}, bio: ${artistBio != null})';
}