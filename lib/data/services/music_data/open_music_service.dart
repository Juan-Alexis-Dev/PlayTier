import 'dart:async';
import 'dart:math';

import '../listenbrainz/listenbrainz_service.dart';
import '../musicbrainz/musicbrainz_service.dart';
import '../wikipedia/wikipedia_service.dart';
import 'music_data_source.dart';

/// Free music data (v0.8): replaces Last.fm, whose API needs a Pro
/// account since 2026-12-01. No API keys.
///
/// - MusicBrainz: artist ids (by name), artist search, genres, the full
///   genre list and Wikidata links. At most 1 request per second (queued
///   by `MusicBrainzService`), so artist ids are cached for the session.
/// - ListenBrainz: top recordings of an artist, recordings of a tag,
///   similar artists (LB Radio), recording names and sitewide charts.
/// - Wikipedia (through Wikidata, else by title): artist biographies.
///
/// Not available for free: similar tags (empty list) and track
/// descriptions (only tags and a MusicBrainz link).
class OpenMusicService implements MusicDataSource {
  OpenMusicService({
    required this._musicBrainz,
    required this._listenBrainz,
    required this._wikipedia,
  });

  final MusicBrainzService _musicBrainz;
  final ListenBrainzService _listenBrainz;
  final WikipediaService _wikipedia;

  /// Lower-case artist name → MusicBrainz id (null = not found).
  final Map<String, Future<String?>> _artistIds = {};
  Future<List<String>>? _allGenres;

  /// Common genres first in [getChartTopTags] (MusicBrainz lists genres
  /// alphabetically, without popularity).
  static const popularGenres = [
    'pop',
    'rock',
    'hip hop',
    'electronic',
    'dance',
    'r&b',
    'indie rock',
    'alternative rock',
    'latin',
    'reggaeton',
    'k-pop',
    'jazz',
    'soul',
    'funk',
    'country',
    'folk',
    'metal',
    'punk',
    'house',
    'techno',
    'indie pop',
    'synth-pop',
    'trap',
    'blues',
    'classical',
    'reggae',
    'latin pop',
    'cumbia',
    'salsa',
    'bachata',
    'regional mexican',
    'ambient',
    'disco',
    'edm',
    'drum and bass',
    'dubstep',
    'grunge',
    'hard rock',
    'heavy metal',
    'emo',
    'pop punk',
    'shoegaze',
    'dream pop',
    'lo-fi',
    'trip hop',
    'gospel',
    'bossa nova',
    'afrobeats',
    'j-pop',
    'city pop',
    'new wave',
    'post-punk',
    'singer-songwriter',
    'soundtrack',
    'rock en español',
    'bolero',
    'ranchera',
    'corridos',
    'flamenco',
    'tango',
  ];

  @override
  Future<List<MusicTag>> getArtistTopTags(String artistName) async {
    final id = await _artistId(artistName);
    if (id == null) return const [];
    return [
      for (final genre in await _musicBrainz.getArtistGenres(id))
        (name: genre.name, count: genre.count),
    ];
  }

  /// No free source has similar tags; Discover works without them.
  @override
  Future<List<String>> getSimilarTags(String tag) async => const [];

  @override
  Future<List<MusicTrack>> getArtistTopTracks(
    String artistName, {
    int limit = 50,
  }) async {
    final id = await _artistId(artistName);
    if (id == null) return const [];
    final recordings = await _listenBrainz.getTopRecordingsForArtist(id);
    return [
      for (final r in recordings.take(limit)) (name: r.name, artist: r.artist),
    ];
  }

  @override
  Future<List<MusicTrack>> getTagTopTracks(String tag, {int limit = 50}) async {
    final ids = await _listenBrainz.getTagRecordings(
      tag.trim().toLowerCase(),
      count: limit,
    );
    return _named(ids.take(limit).toList());
  }

  @override
  Future<List<SimilarArtist>> getSimilarArtists(
    String artistName, {
    int limit = 50,
  }) async {
    final id = await _artistId(artistName);
    if (id == null) return const [];
    final radio = await _listenBrainz.getArtistRadio(
      id,
      maxSimilarArtists: limit,
      recordingsPerArtist: 1,
    );
    final names = [
      for (final MapEntry(:key, :value) in radio.entries)
        if (key != id && value.isNotEmpty) value.first.artistName,
    ].take(limit).toList();
    // ListenBrainz gives no score here: the order is the similarity.
    return [
      for (final (i, name) in names.indexed)
        (name: name, match: 1 - i / max(names.length, 1)),
    ];
  }

  /// Popular tracks of the artists most similar to the track's artist
  /// (ListenBrainz has no free track-to-track similarity).
  @override
  Future<List<MusicTrack>> getSimilarTracks(
    String artistName,
    String trackName, {
    int limit = 50,
  }) async {
    final id = await _artistId(artistName);
    if (id == null) return const [];
    const artists = 10;
    final radio = await _listenBrainz.getArtistRadio(
      id,
      maxSimilarArtists: artists,
      recordingsPerArtist: max(1, (limit / artists).ceil()),
    );
    final lists = [
      for (final MapEntry(:key, :value) in radio.entries)
        if (key != id) value,
    ];
    // One of each artist, then the second of each…
    final ids = <String>[];
    for (var i = 0; ids.length < limit; i++) {
      final before = ids.length;
      for (final list in lists) {
        if (i < list.length && ids.length < limit) {
          ids.add(list[i].recordingMbid);
        }
      }
      if (ids.length == before) break;
    }
    return _named(ids);
  }

  @override
  Future<List<MusicTrack>> getChartTopTracks({int limit = 50}) async {
    final recordings = await _listenBrainz.getSitewideRecordings(count: limit);
    return [for (final r in recordings) (name: r.name, artist: r.artist)];
  }

  @override
  Future<List<String>> getChartTopArtists({int limit = 50}) =>
      _listenBrainz.getSitewideArtists(count: limit);

  /// [popularGenres] first, then the rest of MusicBrainz's genres. If
  /// MusicBrainz fails, only [popularGenres].
  @override
  Future<List<String>> getChartTopTags({int limit = 50}) async {
    var all = const <String>[];
    try {
      all = await (_allGenres ??= _musicBrainz.getAllGenreNames());
    } on Exception {
      _allGenres = null; // Try again next time.
    }
    final seen = <String>{};
    return [
      for (final genre in [...popularGenres, ...all])
        if (seen.add(genre.toLowerCase())) genre,
    ].take(limit).toList();
  }

  @override
  Future<List<String>> searchArtists(String query, {int limit = 8}) async {
    final matches = await _musicBrainz.searchArtists(query, limit: limit);
    final seen = <String>{};
    final names = <String>[];
    for (final m in matches) {
      if (!seen.add(m.name.toLowerCase())) continue;
      names.add(m.name);
      // Remember the id: choosing this artist needs no second search.
      _artistIds.putIfAbsent(m.name.toLowerCase(), () => Future.value(m.id));
    }
    return names;
  }

  /// Tags and the MusicBrainz page of the recording; no description.
  @override
  Future<TrackInfo?> getTrackInfo(String artistName, String trackName) async {
    final recording = await _musicBrainz.searchRecording(artistName, trackName);
    if (recording == null) return null;
    return (
      summary: null,
      tags: recording.tags,
      url: 'https://musicbrainz.org/recording/${recording.id}',
    );
  }

  /// Wikipedia biography and MusicBrainz genres. The article is the one
  /// MusicBrainz links (Wikidata); without that link, an article titled
  /// like the artist that is about music (English, then Spanish).
  @override
  Future<ArtistInfo?> getArtistInfo(String artistName) async {
    final id = await _artistId(artistName);
    final about = id == null ? null : await _musicBrainz.getArtistAbout(id);
    final wikidata = about?.wikidataUrl;
    final wiki =
        (wikidata == null
            ? null
            : await _wikipedia.summaryForWikidata(wikidata)) ??
        await _wikipedia.findArtistSummary(artistName);
    if (id == null && wiki == null) return null;
    return (
      bio: wiki?.extract,
      tags: [
        for (final genre in about?.genres ?? const <MusicBrainzGenre>[])
          genre.name,
      ],
      url:
          wiki?.url ??
          (id == null ? null : 'https://musicbrainz.org/artist/$id'),
    );
  }

  /// MusicBrainz id of [name] (cached, failures included except errors).
  Future<String?> _artistId(String name) {
    final key = name.trim().toLowerCase();
    final pending = _artistIds[key] ??= _musicBrainz.searchArtist(name);
    return pending.catchError((Object e) {
      _artistIds.remove(key); // An error is tried again next time.
      throw e;
    });
  }

  /// Names of recording ids, in order.
  Future<List<MusicTrack>> _named(List<String> ids) async {
    final recordings = await _listenBrainz.getRecordingNames(ids);
    return [for (final r in recordings) (name: r.name, artist: r.artist)];
  }
}
