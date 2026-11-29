import '../../domain/models/result.dart';
import '../../domain/models/search_result.dart';
import '../../domain/models/track.dart';
import '../services/local/app_database.dart';
import '../services/spotify/dto/spotify_playlist_item_dto.dart';
import '../services/spotify/spotify_api_service.dart';

/// Spotify track search with the "already in main" flag (FR-12).
///
/// Keeps the last [cacheSize] searches (query + page) for [cacheMaxAge],
/// so a repeated search makes no request (FR-9.6). Only Spotify's answer
/// is cached: the "already in main" flag is read again every time.
class SearchRepository {
  SearchRepository({
    required this._api,
    required this._db,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SpotifyApiService _api;
  final AppDatabase _db;
  final DateTime Function() _clock;

  /// Results per page. A full page means there may be more.
  static const pageSize = SpotifyApiService.searchLimit;

  /// Searches kept in memory (each page counts as one).
  static const cacheSize = 20;

  /// How long a cached search is used.
  static const cacheMaxAge = Duration(minutes: 10);

  /// `query|offset` → Spotify's answer, least recently used first.
    final _cache =
      <String, ({DateTime at, List<SpotifyPlaylistItemDto> items})>{};

  /// Searches Spotify for tracks matching [query].
  ///
  /// Each result says whether the track is already in the main playlist
  /// (compared by track id with the local copy). An empty or blank
  /// [query] returns an empty list without calling Spotify.
  Future<Result<List<SearchResult>>> search(
    String query, {
    int offset = 0,
  }) async {
    final text = query.trim();
    if (text.isEmpty) return const Result.ok([]);

    try {
      final items = await _cachedSearch(text, offset);
      final inMain = await _idsInMain(items.map((t) => t.id).toSet());
      return Result.ok([
        for (final item in items)
          SearchResult(
            track: _toTrack(item),
            artistNames: [for (final a in item.artists) a.name],
            inMain: inMain.contains(item.id),
          ),
      ]);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Spotify's answer for [text] at [offset], from the cache when fresh.
  Future<List<SpotifyPlaylistItemDto>> _cachedSearch(
    String text,
    int offset,
  ) async {
    final key = '${text.toLowerCase()}|$offset';
    final now = _clock();
    final hit = _cache.remove(key);
    if (hit != null && now.difference(hit.at) < cacheMaxAge) {
      _cache[key] = hit; // most recently used now
      return hit.items;
    }

    final items = await _api.searchTracks(text, offset: offset);
    _cache[key] = (at: now, items: items);
    while (_cache.length > cacheSize) {
      _cache.remove(_cache.keys.first);
    }
    return items;
  }

  /// The subset of [ids] that are in the local main playlist.
  Future<Set<String>> _idsInMain(Set<String> ids) async {
    if (ids.isEmpty) return {};
    final query = _db.selectOnly(_db.tracks)
      ..addColumns([_db.tracks.id])
      ..where(_db.tracks.id.isIn(ids));
    final rows = await query.get();
    return {for (final row in rows) row.read(_db.tracks.id)!};
  }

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