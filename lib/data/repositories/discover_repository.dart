import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';

import '../../domain/engines/genre_cleaner.dart';
import '../../domain/models/discover_mode.dart';
import '../../domain/models/playlist_draft.dart';
import '../../domain/models/rate_limited_exception.dart';
import '../../domain/models/result.dart';
import '../../domain/models/search_result.dart';
import '../../domain/models/track.dart';
import '../services/listenbrainz/listenbrainz_api_exception.dart';
import '../services/music_data/music_data_source.dart';
import '../services/local/app_database.dart';
import '../services/musicbrainz/musicbrainz_api_exception.dart';
import '../services/spotify/dto/spotify_playlist_item_dto.dart';
import '../services/spotify/spotify_api_exception.dart';
import '../services/spotify/spotify_api_service.dart';
import '../../l10n/app_text.dart';
import '../../l10n/discover_mode_text.dart';

/// Shuffles [list] in place. Injected so tests can keep the order.
typedef Shuffler = void Function(List<Object?> list);

/// Discover (FR-10): turns music data suggestions into Spotify tracks the user
/// does not have yet.
///
/// Each discover mode builds a list of music data candidates and passes it to
/// [matchTracks], which:
/// 1. drops candidates already in the main playlist (same name + artist),
///    without calling Spotify;
/// 2. searches each remaining one on Spotify and keeps the first result
///    with the same name and artist (FR-10.6);
/// 3. drops tracks whose Spotify id is in the main playlist, and
///    duplicates (same id, or same song from another album).
///
/// Variety: every run picks its seeds (artists, genres, favourite tracks)
/// at random from a larger pool of the best ones, and shuffles each
/// source's tracks, so running a mode again gives a different list.
class DiscoverRepository {
  DiscoverRepository({
    required this._api,
    required this._db,
    required this._musicData,
    bool Function()? hasToken,
    Shuffler? shuffle,
    DateTime Function()? clock,
  }) : _hasToken = hasToken ?? _always,
       _shuffle = shuffle ?? _randomShuffle,
       _clock = clock ?? DateTime.now;

  static bool _always() => true;

  /// Whether the music data source has its key (ListenBrainz token),
  /// checked every time: the user can add or remove it in Settings.
  final bool Function() _hasToken;

  final SpotifyApiService _api;
  final AppDatabase _db;

  /// Null when no music data source is configured.
  final MusicDataSource? _musicData;

  /// Shuffles a list in place (random by default; tests pass their own).
  final Shuffler _shuffle;

  final DateTime Function() _clock;

  static final _random = Random();
  static void _randomShuffle(List<Object?> list) => list.shuffle(_random);

  /// Default size of a discover playlist. Equal to [maxSearchesPerRun]
  /// (about 1 search per track), so every match from the cache saves a
  /// search instead of only making the playlist longer (FR-10.9).
  static const defaultMaxTracks = 40;

  /// Spotify results checked per candidate.
  static const _resultsPerSearch = 5;

  /// Spotify searches sent at the same time (few, to stay under Spotify's
  /// rate limit in Development Mode).
  static const parallelSearches = 3;

  /// Most Spotify searches per run of a mode, shared by all its parts
  /// (e.g. both halves of mode 2). Searches answered from the cache do not
  /// count (FR-10.9).
  static const maxSearchesPerRun = 40;

  /// Searches left in the current run; null outside a run.
  int? _searchesLeft;

  /// Runs [body] with one budget of [maxSearchesPerRun] searches. Nested
  /// calls (a mode that uses another mode, or [matchTracks]) share it.
  Future<T> _withSearchBudget<T>(Future<T> Function() body) async {
    if (_searchesLeft != null) return body();
    _searchesLeft = maxSearchesPerRun;
    try {
      return await body();
    } finally {
      _searchesLeft = null;
    }
  }

  /// How long a music data → Spotify match stays in the disk cache (FR-10.9).
  static const matchCacheMaxAge = Duration(days: 30);

  /// Spotify match of each music data candidate (by [songKey]), `null` = no
  /// match. Loaded from the disk cache on the first run of the session;
  /// running a mode again re-uses it instead of searching again.
  final Map<String, SpotifyPlaylistItemDto?> _matchCache = {};

  /// Matches found in the current run, not written to disk yet.
  final Map<String, SpotifyPlaylistItemDto?> _unsavedMatches = {};

  bool _cacheLoaded = false;

  /// Mode 1: user's artists with the most tracks in the main playlist,
  /// [artistsPerRun] of them picked at random each run.
  static const artistPool = 25;
  static const artistsPerRun = 10;

  /// Mode 1: top tracks requested per artist. Most popular ones
  /// are often owned already, so this is larger than what is kept.
  static const tracksPerArtist = 15;

  /// Mode 2: genres with the most tracks in the main playlist,
  /// [genresPerRun] of them picked at random each run.
  static const genrePool = 10;
  static const genresPerRun = 5;

  /// Mode 2: user's artists of each genre (top [artistsPerGenrePool]),
  /// [artistsPerGenre] of them picked at random.
  static const artistsPerGenrePool = 5;
  static const artistsPerGenre = 2;

  /// Mode 2: top tracks requested per genre (any artist).
  static const tracksPerTag = 30;

  /// Own parameters: suggestions shared among the chosen artists
  /// (or genres). With few chips each one needs more suggestions, because
  /// the user often has most of an artist's top tracks already.
  static const ownParametersSuggestions = 100;

  /// Top tracks to ask the music data source for each of [count] chosen
  /// values: an even share of [ownParametersSuggestions], never less than
  /// [minimum].
  static int ownShare(int count, {required int minimum}) {
    if (count <= 0) return minimum;
    final share = (ownParametersSuggestions / count).ceil();
    return share < minimum ? minimum : share;
  }

  /// Mode 3: favourite tracks (highest level) used as seeds, picked at
  /// random from the top [seedTrackPool].
  static const seedTrackPool = 20;
  static const seedTracksPerRun = 5;

  /// Mode 3: similar tracks requested per seed track.
  static const similarTracksPerSeed = 20;

  /// Mode 3: user's top artists used as seeds, picked at random from the
  /// top [seedArtistPool].
  static const seedArtistPool = 15;
  static const seedArtistsPerRun = 5;

  /// Mode 3: similar artists requested per seed artist.
  static const similarArtistsPerSeed = 10;

  /// Mode 3: new artists (not in the library) whose top tracks are used,
  /// picked at random from the [newArtistPool] best matches.
  static const newArtistPool = 15;
  static const newArtistsPerRun = 5;

  /// Mode 3: top tracks requested per new artist.
  static const tracksPerNewArtist = 5;

  /// Mode 3: user's top genres used as seeds, picked at random from the
  /// top [seedGenrePool].
  static const seedGenrePool = 8;
  static const seedGenresPerRun = 3;

  /// Mode 3: similar genres (not the seeds) whose top tracks are used.
  static const newGenresPerRun = 3;

  /// Mode 3: top tracks requested per similar genre.
  static const tracksPerNewGenre = 15;

  /// Mode 4: size of each global chart that is read.
  static const chartSize = 50;

  /// Mode 4: chart artists (not in the library) whose top tracks are used.
  static const chartArtistsPerRun = 5;

  /// Mode 4: top tracks requested per chart artist.
  static const tracksPerChartArtist = 3;

  /// Mode 4: chart genres (not in the library) whose top tracks are used.
  static const chartGenresPerRun = 3;

  /// Smart shuffle (FR-19.2): artists and genres taken from [tracks] (the
  /// list on screen, filters included).
  static const similarArtistPool = 10;
  static const similarArtistsPerRun = 5;
  static const similarGenrePool = 5;
  static const similarGenresPerRun = 3;

  /// Suggestions like [tracks] (FR-19.2): new tracks of their main
  /// artists (FR-10.1) and of their genres (FR-10.2), about half each,
  /// not in the main playlist. Artists and genres are picked at random
  /// among the most frequent in [tracks], so each run varies. One run:
  /// at most [maxSearchesPerRun] Spotify searches (cached matches are
  /// free).
  Future<Result<List<SearchResult>>> similarTo(
    List<Track> tracks, {
    int maxTracks = defaultMaxTracks,
  }) => _withSearchBudget(() async {
    if (_musicData == null) return Result.error(_noMusicData);
    final (:artists, :genres) = await _seedsOf(tracks);
    // The genres' artists come from this list too, not from the whole
    // main playlist: otherwise a big artist of the library that is barely
    // in this list fills the suggestions.
    final listArtists = {for (final t in tracks) ...t.artistIds};
    final found = <String, SearchResult>{};
    Exception? lastError;

    void take(Result<PlaylistDraft> result) {
      switch (result) {
        case Ok(:final value):
          for (final t in value.tracks) {
            found.putIfAbsent(
              t.id,
              () => SearchResult(
                track: t,
                artistNames: [
                  for (final id in t.artistIds) ?value.artistNames[id],
                ],
                inMain: false,
              ),
            );
          }
        case Error(:final error):
          lastError = error;
      }
    }

    if (artists.isNotEmpty) {
      take(
        await _newFromYourArtists(
          artists: artists,
          maxTracks: genres.isEmpty ? maxTracks : maxTracks ~/ 2,
        ),
      );
    }
    if (genres.isNotEmpty && found.length < maxTracks) {
      take(
        await _newFromYourGenres(
          genres: genres,
          maxTracks: maxTracks - found.length,
          onlyArtists: listArtists,
        ),
      );
    }
    final error = lastError;
    if (found.isEmpty && error != null) return Result.error(error);
    return Result.ok(found.values.toList());
  });

  /// The main artists' names and the genres of [tracks], most frequent
  /// first, picked at random from the top of each list.
  Future<({List<String> artists, List<String> genres})> _seedsOf(
    List<Track> tracks,
  ) async {
    final byArtist = <String, int>{};
    for (final t in tracks) {
      final main = t.artistIds.firstOrNull;
      if (main != null) byArtist[main] = (byArtist[main] ?? 0) + 1;
    }
    final allArtists = {for (final t in tracks) ...t.artistIds};
    if (allArtists.isEmpty) return (artists: <String>[], genres: <String>[]);

    final names = {
      for (final row in await (_db.select(
        _db.artists,
      )..where((a) => a.id.isIn(byArtist.keys))).get())
        row.id: row.name,
    };
    final genresOf = <String, Set<String>>{};
    for (final row in await (_db.select(
      _db.artistGenres,
    )..where((g) => g.artistId.isIn(allArtists))).get()) {
      (genresOf[row.artistId] ??= {}).add(row.genre);
    }
    final byGenre = <String, int>{};
    for (final t in tracks) {
      for (final genre in {for (final id in t.artistIds) ...?genresOf[id]}) {
        byGenre[genre] = (byGenre[genre] ?? 0) + 1;
      }
    }

    List<String> top(Map<String, int> counts, int pool) =>
        (counts.entries.toList()..sort((a, b) {
              final byCount = b.value.compareTo(a.value);
              return byCount != 0 ? byCount : a.key.compareTo(b.key);
            }))
            .take(pool)
            .map((e) => e.key)
            .toList();

    return (
      artists: _pick([
        for (final id in top(byArtist, similarArtistPool)) ?names[id],
      ], similarArtistsPerRun),
      genres: _pick(top(byGenre, similarGenrePool), similarGenresPerRun),
    );
  }

  /// Discover needs a music data source and its ListenBrainz token; the UI
  /// asks for the token when this is false.
  bool get isAvailable => _musicData != null && _hasToken();

  /// Mode 1, "New music from your artists" (FR-10.1).
  ///
  /// Takes the [artistsPerRun] main artists with the most tracks in the
  /// main playlist, asks the music data source for each one's top
  /// tracks, drops the ones already owned and mixes the rest one artist at
  /// a time (most popular first), so no artist fills the whole list.
  ///
  /// With [artists] (own parameters, FR-10.5) those names are used
  /// instead of the top artists.
  Future<Result<PlaylistDraft>> newFromYourArtists({
    List<String>? artists,
    int maxTracks = defaultMaxTracks,
  }) => _withSearchBudget(
    () => _newFromYourArtists(artists: artists, maxTracks: maxTracks),
  );

  Future<Result<PlaylistDraft>> _newFromYourArtists({
    List<String>? artists,
    int maxTracks = defaultMaxTracks,
  }) async {
    final musicData = _musicData;
    if (musicData == null) return Result.error(_noMusicData);

    try {
      // Own parameters pass the artists: more suggestions per artist.
      final perArtist = artists == null
          ? tracksPerArtist
          : ownShare(artists.length, minimum: tracksPerArtist);
      artists ??= _pick(await _topArtistNames(artistPool), artistsPerRun);
      final topTracks = await Future.wait([
        for (final artist in artists)
          musicData.getArtistTopTracks(artist, limit: perArtist),
      ]);
      // Drop owned tracks before mixing, so every artist keeps its turn.
      final owned = (await _ownedSongs()).keys;
      final fresh = [
        for (final list in topTracks) _shuffled(_fresh(list, owned)),
      ];
      return _draft(
        DiscoverMode.fromArtists,
        await matchTracks(interleave(fresh), maxTracks: maxTracks),
      );
    } on Exception catch (e) {
      return Result.error(_rateLimitedOr(e));
    }
  }

  /// Mode 2, "New music from your genres" (FR-10.2).
  ///
  /// Takes the [genresPerRun] genres with the most tracks in the main
  /// playlist and builds the list in two parts, about half each:
  /// 1. top tracks of the user's own [artistsPerGenre] artists
  ///    of each genre that the user does not have;
  /// 2. then the genre's most popular tracks from any artist
  ///    (`getTagTopTracks`).
  ///
  /// Each part mixes genres one at a time. If part 1 finds fewer tracks,
  /// part 2 fills the rest.
  ///
  /// With [genres] (own parameters, FR-10.5, lower-case as stored) those
  /// are used instead of the top genres.
  Future<Result<PlaylistDraft>> newFromYourGenres({
    List<String>? genres,
    int maxTracks = defaultMaxTracks,
  }) => _withSearchBudget(
    () => _newFromYourGenres(genres: genres, maxTracks: maxTracks),
  );

  Future<Result<PlaylistDraft>> _newFromYourGenres({
    List<String>? genres,
    int maxTracks = defaultMaxTracks,
    Set<String>? onlyArtists,
  }) async {
    final musicData = _musicData;
    if (musicData == null) return Result.error(_noMusicData);

    try {
      // Own parameters pass the genres: more suggestions per genre.
      final perTag = genres == null
          ? tracksPerTag
          : ownShare(genres.length, minimum: tracksPerTag);
      genres ??= _pick(await _topGenres(genrePool), genresPerRun);
      final artistPools = await _topArtistsOfGenres(
        genres,
        perGenre: artistsPerGenrePool,
        onlyArtists: onlyArtists,
      );
      final artistsByGenre = {
        for (final MapEntry(:key, :value) in artistPools.entries)
          key: _pick(value, artistsPerGenre),
      };
      // An artist in several genres is asked for only once.
      final artists = {for (final genre in genres) ...?artistsByGenre[genre]}
          .toList();

      final responses = await Future.wait([
        for (final artist in artists)
          musicData.getArtistTopTracks(artist, limit: tracksPerArtist),
        for (final genre in genres)
          musicData.getTagTopTracks(genre, limit: perTag),
      ]);
      final byArtist = {
        for (final (i, artist) in artists.indexed) artist: responses[i],
      };
      final byTag = responses.sublist(artists.length);

      final owned = (await _ownedSongs()).keys;
      final fromYourArtists = interleave([
        for (final genre in genres)
          interleave([
            for (final artist in artistsByGenre[genre] ?? const <String>[])
              _shuffled(_fresh(byArtist[artist]!, owned)),
          ]),
      ]);
      final fromAnyArtist = interleave([
        for (final list in byTag) _shuffled(_fresh(list, owned)),
      ]);

      // Part 1, up to half of the list.
      final first = await matchTracks(
        fromYourArtists,
        maxTracks: maxTracks ~/ 2,
      );
      if (first case Error(:final error)) return Result.error(error);
      final firstTracks = (first as Ok<List<SearchResult>>).value;

      // Part 2 fills the rest, without repeating part 1.
      final firstIds = {for (final r in firstTracks) r.track.id};
      final firstKeys = {
        for (final r in firstTracks) songKey(r.track.name, r.artistNames.first),
      };
      final second = await matchTracks([
        for (final c in fromAnyArtist)
          if (!firstKeys.contains(songKey(c.name, c.artist))) c,
      ], maxTracks: maxTracks - firstTracks.length);
      return _draft(DiscoverMode.fromGenres, switch (second) {
        Ok(:final value) => Result.ok([
          ...firstTracks,
          for (final r in value)
            if (!firstIds.contains(r.track.id)) r,
        ]),
        // Rate limited in part 2: keep part 1.
        Error(error: RateLimitedException()) when firstTracks.isNotEmpty =>
          Result.ok(firstTracks),
        Error(:final error) => Result.error(error),
      });
    } on Exception catch (e) {
      return Result.error(_rateLimitedOr(e));
    }
  }

  /// Own parameters (FR-10.5): mode 1 with [artists] and/or mode 2 with
  /// [genres].
  ///
  /// With both, each mode gets about half of [maxTracks] and the two
  /// lists are mixed one track at a time, without repeats. The draft is
  /// named "Own parameters"; the view model renames it after the chips.
  Future<Result<PlaylistDraft>> fromOwnParameters({
    List<String> artists = const [],
    List<String> genres = const [],
    int maxTracks = defaultMaxTracks,
  }) => _withSearchBudget(
    () => _fromOwnParameters(
      artists: artists,
      genres: genres,
      maxTracks: maxTracks,
    ),
  );

  Future<Result<PlaylistDraft>> _fromOwnParameters({
    List<String> artists = const [],
    List<String> genres = const [],
    int maxTracks = defaultMaxTracks,
  }) async {
    if (artists.isEmpty && genres.isEmpty) {
      return Result.ok(
        PlaylistDraft(
          name: DiscoverMode.custom.titleIn(AppText.current),
          tracks: const [],
        ),
      );
    }
    if (genres.isEmpty) {
      return _renamed(
        await newFromYourArtists(artists: artists, maxTracks: maxTracks),
      );
    }
    if (artists.isEmpty) {
      return _renamed(
        await newFromYourGenres(genres: genres, maxTracks: maxTracks),
      );
    }

    final byArtists = await newFromYourArtists(
      artists: artists,
      maxTracks: maxTracks ~/ 2,
    );
    if (byArtists case Error(:final error)) return Result.error(error);
    final artistDraft = (byArtists as Ok<PlaylistDraft>).value;
    final artistTracks = artistDraft.tracks;

    final byGenres = await newFromYourGenres(
      genres: genres,
      maxTracks: maxTracks - artistTracks.length,
    );
    if (byGenres case Error(:final error)) {
      // Rate limited in the genre part: keep the artist part.
      if (error is RateLimitedException && artistTracks.isNotEmpty) {
        return Result.ok(
          artistDraft.copyWith(
            name: DiscoverMode.custom.titleIn(AppText.current),
          ),
        );
      }
      return Result.error(error);
    }
    final genreDraft = (byGenres as Ok<PlaylistDraft>).value;
    final artistIds = {for (final t in artistTracks) t.id};
    final genreTracks = [
      for (final t in genreDraft.tracks)
        if (!artistIds.contains(t.id)) t,
    ];

    return Result.ok(
      PlaylistDraft(
        name: DiscoverMode.custom.titleIn(AppText.current),
        tracks: interleave([artistTracks, genreTracks]),
        artistNames: {...artistDraft.artistNames, ...genreDraft.artistNames},
      ),
    );
  }

  static Result<PlaylistDraft> _renamed(Result<PlaylistDraft> result) =>
      switch (result) {
        Ok(:final value) => Result.ok(
          value.copyWith(name: DiscoverMode.custom.titleIn(AppText.current)),
        ),
        Error() => result,
      };

  /// Mode 3, "Music you could like" (FR-10.3): inside your taste.
  ///
  /// Mixes three sources, one track of each per turn:
  /// 1. tracks similar to your favourites (highest level, then most
  ///    recently added) — `track.getSimilar`;
  /// 2. top tracks of artists similar to your top artists that are not in
  ///    your library, best match first — `artist.getSimilar`;
  /// 3. top tracks of genres similar to your top genres (not the genres
  ///    themselves) — `tag.getSimilar`, often empty.
  Future<Result<PlaylistDraft>> musicYouCouldLike({
    int maxTracks = defaultMaxTracks,
  }) => _withSearchBudget(() => _musicYouCouldLike(maxTracks: maxTracks));

  Future<Result<PlaylistDraft>> _musicYouCouldLike({
    int maxTracks = defaultMaxTracks,
  }) async {
    final musicData = _musicData;
    if (musicData == null) return Result.error(_noMusicData);

    try {
      final seedTracks = _pick(
        await _seedTracks(seedTrackPool),
        seedTracksPerRun,
      );
      final seedArtists = _pick(
        await _topArtistNames(seedArtistPool),
        seedArtistsPerRun,
      );
      final seedGenres = _pick(
        await _topGenres(seedGenrePool),
        seedGenresPerRun,
      );

      // Round 1: what is similar to the seeds.
      final similarTracks = await Future.wait([
        for (final seed in seedTracks)
          musicData.getSimilarTracks(
            seed.artist,
            seed.name,
            limit: similarTracksPerSeed,
          ),
      ]);
      final similarArtists = await Future.wait([
        for (final artist in seedArtists)
          musicData.getSimilarArtists(artist, limit: similarArtistsPerSeed),
      ]);
      final similarTags = await Future.wait([
        for (final genre in seedGenres) musicData.getSimilarTags(genre),
      ]);

      final newArtists = _pick(
        rankNewArtists(
          similarArtists,
          known: await _libraryArtistNames(),
        ).take(newArtistPool).toList(),
        newArtistsPerRun,
      );
      final newGenres = _pick(
        _newGenres(similarTags, seeds: seedGenres),
        newGenresPerRun,
      );

      // Round 2: top tracks of the new artists and genres.
      final artistTracks = await Future.wait([
        for (final artist in newArtists)
          musicData.getArtistTopTracks(artist, limit: tracksPerNewArtist),
      ]);
      final genreTracks = await Future.wait([
        for (final genre in newGenres)
          musicData.getTagTopTracks(genre, limit: tracksPerNewGenre),
      ]);

      final owned = (await _ownedSongs()).keys;
      List<MusicTrack> mixed(List<List<MusicTrack>> lists) => interleave([
        for (final list in lists) _shuffled(_fresh(list, owned)),
      ]);

      return _draft(
        DiscoverMode.youCouldLike,
        await matchTracks(
          interleave([
            mixed(similarTracks),
            mixed(artistTracks),
            mixed(genreTracks),
          ]),
          maxTracks: maxTracks,
        ),
      );
    } on Exception catch (e) {
      return Result.error(_rateLimitedOr(e));
    }
  }

  /// Mode 4, "Music to try" (FR-10.4): outside your taste.
  ///
  /// Uses the source's global charts and keeps only what is different from
  /// the library: no artist you have, no genre you have. Mixes three
  /// sources, one track of each per turn:
  /// 1. chart top tracks;
  /// 2. top tracks of [chartArtistsPerRun] chart artists picked at random;
  /// 3. top tracks of [chartGenresPerRun] chart genres picked at random
  ///    (tags that are not genres, like "seen live", are skipped).
  Future<Result<PlaylistDraft>> musicToTry({
    int maxTracks = defaultMaxTracks,
  }) => _withSearchBudget(() => _musicToTry(maxTracks: maxTracks));

  Future<Result<PlaylistDraft>> _musicToTry({
    int maxTracks = defaultMaxTracks,
  }) async {
    final musicData = _musicData;
    if (musicData == null) return Result.error(_noMusicData);

    try {
      final knownArtists = await _libraryArtistNames();
      final knownGenres = await _libraryGenres();

      final chartTracks = await musicData.getChartTopTracks(limit: chartSize);
      final chartArtists = await musicData.getChartTopArtists(limit: chartSize);
      final chartTags = await musicData.getChartTopTags(limit: chartSize);

      // Random picks among every chart artist/genre that is new to you.
      final newArtists = _pick([
        for (final artist in chartArtists)
          if (!knownArtists.contains(normalize(artist))) artist,
      ], chartArtistsPerRun);
      final newGenres = _pick([
        for (final genre in GenreCleaner.clean(
          [for (final tag in chartTags) (name: tag, count: 0)],
          artistName: '',
          limit: null,
        ))
          if (!knownGenres.contains(normalize(genre))) genre,
      ], chartGenresPerRun);

      final artistTracks = await Future.wait([
        for (final artist in newArtists)
          musicData.getArtistTopTracks(artist, limit: tracksPerChartArtist),
      ]);
      final genreTracks = await Future.wait([
        for (final genre in newGenres)
          musicData.getTagTopTracks(genre, limit: tracksPerNewGenre),
      ]);

      // Not owned and not by an artist of the library.
      final owned = (await _ownedSongs()).keys;
      List<MusicTrack> outside(List<MusicTrack> tracks) => _shuffled([
        for (final t in _fresh(tracks, owned))
          if (!knownArtists.contains(normalize(t.artist))) t,
      ]);

      return _draft(
        DiscoverMode.toTry,
        await matchTracks(
          interleave([
            outside(chartTracks),
            interleave([for (final list in artistTracks) outside(list)]),
            interleave([for (final list in genreTracks) outside(list)]),
          ]),
          maxTracks: maxTracks,
        ),
      );
    } on Exception catch (e) {
      return Result.error(_rateLimitedOr(e));
    }
  }

  /// Matches music data [candidates] to Spotify tracks not in the main
  /// playlist, keeping the candidates' order, up to [maxTracks].
  ///
  /// Results have `inMain: false`. Candidates with no Spotify match are
  /// skipped. Stops after [maxSearchesPerRun] new searches. If Spotify
  /// starts limiting requests, returns what was found so far, or a
  /// [RateLimitedException] if nothing was. Other errors return [Error].
  Future<Result<List<SearchResult>>> matchTracks(
    List<MusicTrack> candidates, {
    int maxTracks = defaultMaxTracks,
  }) => _withSearchBudget(() => _matchTracks(candidates, maxTracks: maxTracks));

  Future<Result<List<SearchResult>>> _matchTracks(
    List<MusicTrack> candidates, {
    int maxTracks = defaultMaxTracks,
  }) async {
    try {
      final owned = await _ownedSongs();

      // Skip owned and repeated candidates before searching.
      final candidateKeys = <String>{};
      final pending = [
        for (final c in candidates)
          if (!owned.keys.contains(songKey(c.name, c.artist)) &&
              candidateKeys.add(songKey(c.name, c.artist)))
            c,
      ];

      await _loadMatchCache();
      try {
        return Result.ok(await _match(pending, owned, maxTracks));
      } on RateLimitedException catch (e) {
        return Result.error(e);
      } finally {
        await _saveMatchCache(); // also what was found before a 429
      }
    } on Exception catch (e) {
      return Result.error(_rateLimitedOr(e));
    }
  }

  /// The search loop of [matchTracks]. Throws [RateLimitedException] when
  /// Spotify limits requests before anything was found.
  Future<List<SearchResult>> _match(
    List<MusicTrack> pending,
    ({Set<String> ids, Set<String> keys}) owned,
    int maxTracks,
  ) async {
    final matches = <SearchResult>[];
    final matchIds = <String>{};
    final matchKeys = <String>{};
    var next = 0;
    while (next < pending.length && matches.length < maxTracks) {
      // Next batch: up to [parallelSearches] candidates, without going
      // over the run's search budget (cached ones are free).
      final batch = <MusicTrack>[];
      while (next < pending.length && batch.length < parallelSearches) {
        final c = pending[next];
        final cached = _matchCache.containsKey(songKey(c.name, c.artist));
        if (!cached) {
          if (_searchesLeft! <= 0) break;
          _searchesLeft = _searchesLeft! - 1;
        }
        batch.add(c);
        next++;
      }
      if (batch.isEmpty) break;

      final List<SpotifyPlaylistItemDto?> found;
      try {
        found = await Future.wait(batch.map(_findOnSpotify));
      } on SpotifyApiException catch (e) {
        if (e.statusCode != 429) rethrow;
        // Rate limited: keep what we have.
        if (matches.isEmpty) throw const RateLimitedException('Spotify');
        break;
      }

      for (final item in found) {
        if (item == null || matches.length >= maxTracks) continue;
        if (owned.ids.contains(item.id) || !matchIds.add(item.id)) continue;
        // Same song under Spotify's name, or from another album
        // (single vs album version).
        final key = songKey(item.name, item.artists.first.name);
        if (owned.keys.contains(key) || !matchKeys.add(key)) continue;

        matches.add(
          SearchResult(
            track: _toTrack(item),
            artistNames: [for (final a in item.artists) a.name],
            inMain: false,
          ),
        );
      }
    }
    return matches;
  }

  /// Loads the disk cache once per session and drops expired rows.
  Future<void> _loadMatchCache() async {
    if (_cacheLoaded) return;
    _cacheLoaded = true;
    final cutoff = _clock().subtract(matchCacheMaxAge);
    await (_db.delete(
      _db.discoverMatches,
    )..where((m) => m.cachedAt.isSmallerThanValue(cutoff))).go();
    for (final row in await _db.select(_db.discoverMatches).get()) {
      final json = row.trackJson;
      _matchCache.putIfAbsent(
        row.key,
        () => json == null
            ? null
            : SpotifyPlaylistItemDto.tryParseTrack(
                jsonDecode(json) as Map<String, dynamic>,
              ),
      );
    }
  }

  /// Writes the matches of this run to the disk cache.
  Future<void> _saveMatchCache() async {
    if (_unsavedMatches.isEmpty) return;
    final now = _clock();
    final rows = [
      for (final MapEntry(:key, :value) in _unsavedMatches.entries)
        DiscoverMatchesCompanion.insert(
          key: key,
          trackJson: Value(
            value == null ? null : jsonEncode(_trackJson(value)),
          ),
          cachedAt: now,
        ),
    ];
    _unsavedMatches.clear();
    await _db.batch(
      (b) => b.insertAll(
        _db.discoverMatches,
        rows,
        mode: InsertMode.insertOrReplace,
      ),
    );
  }

  /// [item] as Spotify track JSON, readable by `tryParseTrack`.
  static Map<String, dynamic> _trackJson(SpotifyPlaylistItemDto item) => {
    'type': 'track',
    'id': item.id,
    'uri': item.uri,
    'name': item.name,
    'duration_ms': item.durationMs,
    'album': {
      'id': item.albumId,
      'name': item.albumName,
      'release_date': ?item.releaseDate,
      'images': [
        if (item.coverUrl != null) {'url': item.coverUrl},
      ],
    },
    'artists': [
      for (final a in item.artists) {'id': a.id, 'name': a.name},
    ],
  };

  /// Wraps matched tracks in a draft named after [mode].
  static Result<PlaylistDraft> _draft(
    DiscoverMode mode,
    Result<List<SearchResult>> matched,
  ) {
    return switch (matched) {
      Ok(:final value) => Result.ok(
        PlaylistDraft(
          name: mode.titleIn(AppText.current),
          tracks: [for (final r in value) r.track],
          artistNames: artistNamesOf(value),
        ),
      ),
      Error(:final error) => Result.error(error),
    };
  }

  /// Artist id → name of every matched track, so the preview can show
  /// artists that are not in the local database.
  static Map<String, String> artistNamesOf(List<SearchResult> results) => {
    for (final r in results)
      for (final (i, id) in r.track.artistIds.indexed)
        if (i < r.artistNames.length) id: r.artistNames[i],
  };

  /// Main artists (position 0) by number of tracks in the main playlist,
  /// most first; ties by name.
  Future<List<String>> _topArtistNames(int limit) async {
    final rows = await _db
        .customSelect(
          'SELECT a.name AS name, COUNT(*) AS c '
          'FROM track_artists ta '
          'JOIN artists a ON a.id = ta.artist_id '
          'WHERE ta.position = 0 '
          'GROUP BY a.id '
          'ORDER BY c DESC, a.name '
          'LIMIT $limit',
        )
        .get();
    return [for (final row in rows) row.read<String>('name')];
  }

  /// Genres by number of tracks in the main playlist, most first; ties by
  /// name. A track counts for a genre when any of its artists has it
  /// (same rule as the Genres tab).
  Future<List<String>> _topGenres(int limit) async {
    final rows = await _db
        .customSelect(
          'SELECT ag.genre AS genre, COUNT(DISTINCT ta.track_id) AS c '
          'FROM artist_genres ag '
          'JOIN track_artists ta ON ta.artist_id = ag.artist_id '
          'GROUP BY ag.genre '
          'ORDER BY c DESC, ag.genre '
          'LIMIT $limit',
        )
        .get();
    return [for (final row in rows) row.read<String>('genre')];
  }

  /// For each of [genres], its main artists (position 0) with the most
  /// tracks in the main playlist, up to [perGenre]; ties by name. With
  /// [onlyArtists] (ids), only those artists (the smart shuffle's list).
  Future<Map<String, List<String>>> _topArtistsOfGenres(
    List<String> genres, {
    required int perGenre,
    Set<String>? onlyArtists,
  }) async {
    if (genres.isEmpty) return {};
    final rows = await _db
        .customSelect(
          'SELECT ag.genre AS genre, a.id AS id, a.name AS name, '
          'COUNT(*) AS c '
          'FROM artist_genres ag '
          'JOIN artists a ON a.id = ag.artist_id '
          'JOIN track_artists ta ON ta.artist_id = a.id '
          'WHERE ta.position = 0 '
          'GROUP BY ag.genre, a.id '
          'ORDER BY c DESC, a.name',
        )
        .get();

    final wanted = genres.toSet();
    final result = <String, List<String>>{};
    for (final row in rows) {
      final genre = row.read<String>('genre');
      if (!wanted.contains(genre)) continue;
      if (onlyArtists != null &&
          !onlyArtists.contains(row.read<String>('id'))) {
        continue;
      }
      final list = result.putIfAbsent(genre, () => []);
      if (list.length < perGenre) list.add(row.read<String>('name'));
    }
    return result;
  }

  /// Favourite tracks of the main playlist with their main artist: highest
  /// level first, then most recently added.
  Future<List<MusicTrack>> _seedTracks(int limit) async {
    final rows = await _db
        .customSelect(
          'SELECT t.name AS name, a.name AS artist '
          'FROM tracks t '
          'JOIN track_artists ta ON ta.track_id = t.id AND ta.position = 0 '
          'JOIN artists a ON a.id = ta.artist_id '
          'LEFT JOIN track_levels l ON l.track_id = t.id '
          'ORDER BY COALESCE(l.level, 1) DESC, '
          't.added_at IS NULL, t.added_at DESC, t.position '
          'LIMIT $limit',
        )
        .get();
    return [
      for (final row in rows)
        (name: row.read<String>('name'), artist: row.read<String>('artist')),
    ];
  }

  /// Normalized names of every artist in the library.
  Future<Set<String>> _libraryArtistNames() async {
    final rows = await _db.select(_db.artists).get();
    return {for (final row in rows) normalize(row.name)};
  }

  /// Normalized genres of every artist in the library.
  Future<Set<String>> _libraryGenres() async {
    final rows = await _db.select(_db.artistGenres).get();
    return {for (final row in rows) normalize(row.genre)};
  }

  /// Similar artists from several seeds, best total match first, without
  /// the [known] (normalized) names. Ties keep the order of appearance.
  static List<String> rankNewArtists(
    List<List<SimilarArtist>> similar, {
    required Set<String> known,
  }) {
    final scores = <String, double>{};
    final names = <String, String>{};
    for (final list in similar) {
      for (final artist in list) {
        final key = normalize(artist.name);
        if (known.contains(key)) continue;
        names.putIfAbsent(key, () => artist.name);
        scores[key] = (scores[key] ?? 0) + artist.match;
      }
    }
    final keys = scores.keys.toList();
    // Stable sort: `keys` is in order of appearance.
    final order = {for (final (i, k) in keys.indexed) k: i};
    keys.sort((a, b) {
      final byScore = scores[b]!.compareTo(scores[a]!);
      return byScore != 0 ? byScore : order[a]!.compareTo(order[b]!);
    });
    return [for (final key in keys) names[key]!];
  }

  /// Similar tags mixed one seed at a time, lower-cased, without repeats
  /// or the [seeds] themselves.
  static List<String> _newGenres(
    List<List<String>> similar, {
    required List<String> seeds,
  }) {
    final seen = {for (final s in seeds) s.toLowerCase()};
    return [
      for (final tag in interleave(similar))
        if (seen.add(tag.toLowerCase())) tag.toLowerCase(),
    ];
  }

  /// [count] items of [pool] picked at random (the first ones when the
  /// shuffle keeps the order, as in tests).
  List<T> _pick<T>(List<T> pool, int count) =>
      _shuffled(pool).take(count).toList();

  /// A shuffled copy of [list].
  List<T> _shuffled<T>(List<T> list) {
    final copy = List.of(list);
    _shuffle(copy);
    return copy;
  }

  /// [tracks] without the songs whose key is in [owned].
  static List<MusicTrack> _fresh(List<MusicTrack> tracks, Set<String> owned) =>
      [
        for (final t in tracks)
          if (!owned.contains(songKey(t.name, t.artist))) t,
      ];

  /// Takes the 1st item of every list, then the 2nd, and so on.
  ///
  /// `[[a1, a2], [b1], [c1, c2, c3]]` → `[a1, b1, c1, a2, c2, c3]`.
  static List<T> interleave<T>(List<List<T>> lists) {
    final result = <T>[];
    final longest = lists.fold(0, (max, l) => l.length > max ? l.length : max);
    for (var i = 0; i < longest; i++) {
      for (final list in lists) {
        if (i < list.length) result.add(list[i]);
      }
    }
    return result;
  }

  static final _noMusicData = Exception('No music data source is configured.');

  /// Rate-limit errors of Spotify and ListenBrainz (HTTP 429) and
  /// MusicBrainz (HTTP 503) become a [RateLimitedException], so the UI can
  /// say "try again later".
  static Exception _rateLimitedOr(Exception e) => switch (e) {
    SpotifyApiException(statusCode: 429) => const RateLimitedException(
      'Spotify',
    ),
    ListenBrainzApiException(statusCode: 429) => const RateLimitedException(
      'ListenBrainz',
    ),
    MusicBrainzApiException(statusCode: 503) => const RateLimitedException(
      'MusicBrainz',
    ),
    _ => e,
  };

  /// First Spotify track with the candidate's name and artist, or null.
  Future<SpotifyPlaylistItemDto?> _findOnSpotify(MusicTrack candidate) async {
    final key = songKey(candidate.name, candidate.artist);
    if (_matchCache.containsKey(key)) return _matchCache[key];
    final match = await _searchSpotify(candidate);
    _unsavedMatches[key] = match;
    return _matchCache[key] = match;
  }

  Future<SpotifyPlaylistItemDto?> _searchSpotify(MusicTrack candidate) async {
    final name = _clean(candidate.name);
    final artist = _clean(candidate.artist);
    final items = await _api.searchTracks(
      'track:"$name" artist:"$artist"',
      limit: _resultsPerSearch,
    );

    final wantedName = normalize(candidate.name);
    final wantedArtist = normalize(candidate.artist);
    for (final item in items) {
      if (item.artists.isEmpty) continue;
      if (normalize(item.name) != wantedName) continue;
      if (item.artists.any((a) => normalize(a.name) == wantedArtist)) {
        return item;
      }
    }
    return null;
  }

  /// Ids and name+artist keys of every song in the main playlist.
  ///
  /// A track with several artists gets one key per artist, so a
  /// candidate credited to any of them is recognised.
  Future<({Set<String> ids, Set<String> keys})> _ownedSongs() async {
    final rows = await _db
        .customSelect(
          'SELECT t.id AS id, t.name AS name, a.name AS artist '
          'FROM tracks t '
          'JOIN track_artists ta ON ta.track_id = t.id '
          'JOIN artists a ON a.id = ta.artist_id',
        )
        .get();

    final ids = <String>{};
    final keys = <String>{};
    for (final row in rows) {
      ids.add(row.read<String>('id'));
      keys.add(songKey(row.read<String>('name'), row.read<String>('artist')));
    }
    // Tracks without artist rows still count by id.
    final idRows = await (_db.selectOnly(
      _db.tracks,
    )..addColumns([_db.tracks.id])).get();
    ids.addAll(idRows.map((r) => r.read(_db.tracks.id)!));
    return (ids: ids, keys: keys);
  }

  /// Key used to compare songs across the music data source, Spotify and
  /// the library.
  static String songKey(String name, String artist) =>
      '${normalize(name)}|${normalize(artist)}';

  /// Lower-case, without "(…)" / "[…]" parts, " - Remastered"-style
  /// suffixes, spaces or punctuation.
  ///
  /// `"Starlight - Remastered 2011"` and `"Starlight (Live)"` both become
  /// `"starlight"`. If nothing is left, the lower-cased text is returned.
  static String normalize(String text) {
    final lower = text.toLowerCase().trim();
    final result = lower
        .replaceAll(RegExp(r'[\(\[][^\)\]]*[\)\]]'), ' ')
        .replaceAll(RegExp(r'\s+-\s+.*$'), '')
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
    return result.isEmpty ? lower : result;
  }

  /// Removes quotes so they do not break Spotify's field filters.
  static String _clean(String text) => text.replaceAll('"', '').trim();

  static Track _toTrack(SpotifyPlaylistItemDto item) => Track(
    id: item.id,
    uri: item.uri,
    name: item.name,
    artistIds: [for (final a in item.artists) a.id],
    albumId: item.albumId,
    albumName: item.albumName,
    duration: Duration(milliseconds: item.durationMs),
    releaseDate: item.releaseDate,
    coverUrl: item.coverUrl,
  );
}
