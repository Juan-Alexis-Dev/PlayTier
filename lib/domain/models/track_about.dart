/// What the About sheet shows for a track (FR-14).
///
/// Immutable. Descriptions come from the music data source (Wikipedia
/// biographies, MusicBrainz tags); [genres] from the library (genre
/// enrichment) or, for tracks outside it, from the source's tags;
/// [releaseDate] from the library. Any field may be missing.
class TrackAbout {
  const TrackAbout({
    this.trackDescription,
    this.artistName,
    this.artistBio,
    this.genres = const [],
    this.releaseDate,
    this.moreInfoUrl,
  });

  /// Nothing found anywhere.
  static const empty = TrackAbout();

  /// Plain-text description of the track.
  final String? trackDescription;

  /// Artist the bio belongs to (the track's main artist).
  final String? artistName;

  /// Plain-text biography summary of [artistName].
  final String? artistBio;

  /// Lower-case genre names, best first.
  final List<String> genres;

  /// `YYYY`, `YYYY-MM` or `YYYY-MM-DD`, as Spotify returns it.
  final String? releaseDate;

  /// Page with more about the track or the artist (Wikipedia,
  /// MusicBrainz…), for the attribution.
  final String? moreInfoUrl;

  /// True when the source had a description of the track or the artist.
  bool get hasDescription => trackDescription != null || artistBio != null;

  TrackAbout copyWith({
    String? trackDescription,
    String? artistName,
    String? artistBio,
    List<String>? genres,
    String? releaseDate,
    String? moreInfoUrl,
  }) {
    return TrackAbout(
      trackDescription: trackDescription ?? this.trackDescription,
      artistName: artistName ?? this.artistName,
      artistBio: artistBio ?? this.artistBio,
      genres: genres ?? this.genres,
      releaseDate: releaseDate ?? this.releaseDate,
      moreInfoUrl: moreInfoUrl ?? this.moreInfoUrl,
    );
  }

  @override
  String toString() =>
      'TrackAbout(artist: $artistName, genres: $genres, '
      'track text: ${trackDescription != null}, bio: ${artistBio != null})';
}
