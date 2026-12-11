import 'package:drift/drift.dart';

import '../../domain/engines/genre_cleaner.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/result.dart';
import '../../domain/models/track_about.dart';
import '../services/music_data/music_data_source.dart';
import '../services/local/app_database.dart';

/// Data for the About sheet (FR-14): track and artist info from the music
/// data source (MusicBrainz/Wikipedia since v0.8) plus
/// what the library knows (genres, release date).
///
/// Uses no Spotify call. Results are cached in memory for the session,
/// misses included, so reopening the sheet costs nothing. When the source
/// fails (offline, rate limit) the local data is still returned and the
/// result is not cached, so the next open tries again.
class AboutRepository {
  AboutRepository({required this._db, this._musicData});

  final AppDatabase _db;

  /// Null when no music data source is configured: only local data is
  /// returned.
  final MusicDataSource? _musicData;

  /// Track id → info, for this session.
  final Map<String, TrackAbout> _cache = {};

  /// Info for the track in [state]. Fails only if the database does.
  Future<Result<TrackAbout>> get(PlaybackState state) async {
    final cached = _cache[state.trackId];
    if (cached != null) return Result.ok(cached);

    try {
      final local = await _local(state.trackId);
      final artist = state.artistNames.isEmpty ? null : state.artistNames.first;
      final musicData = _musicData;
      if (musicData == null || artist == null) {
        final about = TrackAbout(
          artistName: artist,
          genres: local.genres,
          releaseDate: local.releaseDate,
        );
        _cache[state.trackId] = about;
        return Result.ok(about);
      }

      var failed = false;
      Future<T?> safe<T>(Future<T?> Function() call) async {
        try {
          return await call();
        } on Exception {
          failed = true;
          return null;
        }
      }

      final (trackInfo, artistInfo) = await (
        safe(() => musicData.getTrackInfo(artist, state.trackName)),
        safe(() => musicData.getArtistInfo(artist)),
      ).wait;

      final tags = [...?trackInfo?.tags, ...?artistInfo?.tags];
      final about = TrackAbout(
        trackDescription: trackInfo?.summary,
        artistName: artist,
        artistBio: artistInfo?.bio,
        genres: local.genres.isNotEmpty
            ? local.genres
            : GenreCleaner.clean([
                for (final tag in tags) (name: tag, count: 0),
              ], artistName: artist),
        releaseDate: local.releaseDate,
        // The page of the text shown: the track's if it has a description,
        // else the artist's (e.g. Wikipedia), else any.
        moreInfoUrl: trackInfo?.summary != null
            ? trackInfo?.url
            : artistInfo?.url ?? trackInfo?.url,
      );
      if (!failed) _cache[state.trackId] = about;
      return Result.ok(about);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Genres (main artist first) and release date, if the track is in the
  /// main playlist.
  Future<({List<String> genres, String? releaseDate})> _local(
    String trackId,
  ) async {
    final track = await (_db.select(
      _db.tracks,
    )..where((t) => t.id.equals(trackId))).getSingleOrNull();
    if (track == null) return (genres: const <String>[], releaseDate: null);

    final query =
        _db.select(_db.artistGenres).join([
            innerJoin(
              _db.trackArtists,
              _db.trackArtists.artistId.equalsExp(_db.artistGenres.artistId),
            ),
          ])
          ..where(_db.trackArtists.trackId.equals(trackId))
          ..orderBy([OrderingTerm.asc(_db.trackArtists.position)]);
    final rows = await query.get();
    final genres = <String>{
      for (final row in rows) row.readTable(_db.artistGenres).genre,
    };
    return (genres: genres.toList(), releaseDate: track.releaseDate);
  }
}
