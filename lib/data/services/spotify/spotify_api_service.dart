import 'dart:convert';

import 'package:http/http.dart' as http;

import 'dto/spotify_artist_dto.dart';
import 'dto/spotify_device_dto.dart';
import 'dto/spotify_player_dto.dart';
import 'dto/spotify_playlist_dto.dart';
import 'dto/spotify_playlist_item_dto.dart';
import 'spotify_api_exception.dart';

/// Spotify Web API calls.
///
/// Uses the February 2026 Development Mode endpoints: `/playlists/{id}/items`
/// (not `/tracks`) and `/artists/{id}` (the batch `/artists` was removed).
class SpotifyApiService {
  SpotifyApiService(this._client);

  /// Normally a `SpotifyHttpClient` (auth, refresh, backoff).
  final http.Client _client;

  static const _baseUrl = 'https://api.spotify.com/v1';

  /// Id of the logged-in user (`GET /me`).
  Future<String> getCurrentUserId() async {
    final json = await _getJson(Uri.parse('$_baseUrl/me'));
    return json['id'] as String;
  }

  /// All playlists the user owns or follows, following pagination.
  Future<List<SpotifyPlaylistDto>> getMyPlaylists() async {
    final playlists = <SpotifyPlaylistDto>[];
    await _forEachPage(Uri.parse('$_baseUrl/me/playlists?limit=50'), (item) {
      playlists.add(SpotifyPlaylistDto.fromJson(item));
    });
    return playlists;
  }

  /// Id, `snapshot_id`, name and cover of a playlist (one cheap call).
  Future<SpotifyPlaylistDto> getPlaylistInfo(String playlistId) async {
    final json = await _getJson(
      Uri.parse('$_baseUrl/playlists/$playlistId')
          .replace(queryParameters: {'fields': 'id,snapshot_id,name,images'}),
    );
    return SpotifyPlaylistDto.fromJson(json);
  }

  /// Playable tracks of a playlist, in playlist order.
  ///
  /// Local files, episodes and unplayable tracks are skipped.
  Future<List<SpotifyPlaylistItemDto>> getPlaylistItems(
    String playlistId,
  ) async {
    final tracks = <SpotifyPlaylistItemDto>[];
    final firstPage = Uri.parse('$_baseUrl/playlists/$playlistId/items')
        .replace(queryParameters: {'market': 'from_token', 'limit': '50'});
    await _forEachPage(firstPage, (item) {
      final track = SpotifyPlaylistItemDto.tryParse(item);
      if (track != null) tracks.add(track);
    });
    return tracks;
  }

  /// Liked Songs at a glance (FR-16.3): how many, and when the newest was
  /// liked. One call (`GET /me/tracks?limit=1`), to tell if anything
  /// changed since the last sync.
  Future<({int total, DateTime? newestAddedAt})> getSavedTracksSummary() async {
    final json = await _getJson(
      Uri.parse('$_baseUrl/me/tracks').replace(queryParameters: {'limit': '1'}),
    );
    final items = json['items'] as List<dynamic>? ?? const [];
    final first = items.firstOrNull;
    return (
      total: json['total'] as int? ?? 0,
      newestAddedAt: first is Map<String, dynamic>
          ? DateTime.tryParse(first['added_at'] as String? ?? '')
          : null,
    );
  }

  /// Liked Songs, newest first (FR-16.2): 1 call per 50 tracks. Local
  /// files and unplayable tracks are skipped.
  Future<List<SpotifyPlaylistItemDto>> getSavedTracks() async {
    final tracks = <SpotifyPlaylistItemDto>[];
    final firstPage = Uri.parse('$_baseUrl/me/tracks')
        .replace(queryParameters: {'market': 'from_token', 'limit': '50'});
    await _forEachPage(firstPage, (item) {
      final track = SpotifyPlaylistItemDto.tryParse(item);
      if (track != null) tracks.add(track);
    });
    return tracks;
  }

  /// Most URIs per `PUT`/`DELETE /me/library` request.
  static const libraryUrisPerRequest = 40;

  /// Saves [uris] to Liked Songs (`PUT /me/library`, FR-16.4), in chunks
  /// of [libraryUrisPerRequest].
  Future<void> saveToLibrary(List<String> uris) async {
    for (final chunk in _chunks(uris, libraryUrisPerRequest)) {
      await _send('PUT', _libraryUri(chunk));
    }
  }

  /// Removes [uris] from Liked Songs (`DELETE /me/library`, FR-16.4).
  Future<void> removeFromLibrary(List<String> uris) async {
    for (final chunk in _chunks(uris, libraryUrisPerRequest)) {
      await _send('DELETE', _libraryUri(chunk));
    }
  }

  Uri _libraryUri(List<String> uris) =>
      Uri.parse('$_baseUrl/me/library')
          .replace(queryParameters: {'uris': uris.join(',')});

  /// One artist with its genres (used by genre enrichment in v0.4).
  Future<SpotifyArtistDto> getArtist(String artistId) async {
    final json = await _getJson(Uri.parse('$_baseUrl/artists/$artistId'));
    return SpotifyArtistDto.fromJson(json);
  }

  /// One track (`GET /tracks/{id}`), or null if it is not playable.
  Future<SpotifyPlaylistItemDto?> getTrack(String trackId) async {
    final json = await _getJson(
      Uri.parse('$_baseUrl/tracks/$trackId')
          .replace(queryParameters: {'market': 'from_token'}),
    );
    return SpotifyPlaylistItemDto.tryParseTrack(json);
  }

  /// Max results per search request in Development Mode (Feb 2026).
  static const searchLimit = 10;

  /// Playable tracks matching [query] (`GET /search?type=track`).
  ///
  /// [limit] is clamped to 1–[searchLimit]; use [offset] for more pages.
  Future<List<SpotifyPlaylistItemDto>> searchTracks(
    String query, {
    int limit = searchLimit,
    int offset = 0,
  }) async {
    final json = await _getJson(
      Uri.parse('$_baseUrl/search').replace(
        queryParameters: {
          'q': query,
          'type': 'track',
          'market': 'from_token',
          'limit': '${limit.clamp(1, searchLimit)}',
          'offset': '$offset',
        },
      ),
    );
    final tracks = json['tracks'] as Map<String, dynamic>? ?? const {};
    return [
      for (final item in tracks['items'] as List<dynamic>? ?? const [])
        if (item is Map<String, dynamic>)
          ?SpotifyPlaylistItemDto.tryParseTrack(item),
    ];
  }

  // ---------------------------------------------------------------------
  // Playlist writing.
  // ---------------------------------------------------------------------

  /// Max items per add/replace request (Web API limit).
  static const itemsPerRequest = 100;

  /// Creates a playlist owned by the user (`POST /me/playlists`).
  Future<SpotifyPlaylistDto> createPlaylist(
    String name, {
    bool public = false,
    String description = '',
  }) async {
    final response = await _send(
      'POST',
      Uri.parse('$_baseUrl/me/playlists'),
      body: {'name': name, 'public': public, 'description': description},
    );
    return SpotifyPlaylistDto.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Replaces every item of a playlist with [uris], keeping their order.
  ///
  /// The first chunk of 100 uses `PUT` (replaces), the rest `POST`
  /// (appends). An empty [uris] empties the playlist. Duplicates are kept.
  Future<void> replacePlaylistItems(
    String playlistId,
    List<String> uris,
  ) async {
    final uri = _itemsUri(playlistId);
    final chunks = _chunks(uris);
    await _send('PUT', uri, body: {'uris': chunks.firstOrNull ?? <String>[]});
    for (final chunk in chunks.skip(1)) {
      await _send('POST', uri, body: {'uris': chunk});
    }
  }

  /// Appends [uris] to a playlist in order, in chunks of 100.
  ///
  /// Returns the playlist's new `snapshot_id` (from the last chunk), or
  /// null if Spotify did not send one.
  Future<String?> addPlaylistItems(String playlistId, List<String> uris) async {
    final uri = _itemsUri(playlistId);
    String? snapshotId;
    for (final chunk in _chunks(uris)) {
      final response = await _send('POST', uri, body: {'uris': chunk});
      snapshotId = _snapshotOf(response) ?? snapshotId;
    }
    return snapshotId;
  }

  /// Removes every occurrence of [uris] from a playlist, in chunks of 100.
  ///
  /// Returns the playlist's new `snapshot_id` (from the last chunk), or
  /// null if Spotify did not send one.
  Future<String?> removePlaylistItems(
    String playlistId,
    List<String> uris,
  ) async {
    final uri = _itemsUri(playlistId);
    String? snapshotId;
    for (final chunk in _chunks(uris)) {
      final response = await _send(
        'DELETE',
        uri,
        body: {
          'items': [
            for (final u in chunk) {'uri': u},
          ],
        },
      );
      snapshotId = _snapshotOf(response) ?? snapshotId;
    }
    return snapshotId;
  }

  static String? _snapshotOf(http.Response response) {
    try {
      final json = jsonDecode(response.body);
      return json is Map<String, dynamic>
          ? json['snapshot_id'] as String?
          : null;
    } on FormatException {
      return null;
    }
  }

  /// Replaces a playlist's cover with [jpegBase64] (a base64 JPEG of at
  /// most 256 KB). Needs the `ugc-image-upload` scope.
  Future<void> uploadPlaylistCover(String playlistId, String jpegBase64) async {
    final response = await _client.put(
      Uri.parse('$_baseUrl/playlists/$playlistId/images'),
      headers: const {'Content-Type': 'image/jpeg'},
      // As bytes: a String body would add "; charset=utf-8" to the type.
      body: ascii.encode(jpegBase64),
    );
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw SpotifyApiException(response.statusCode, response.body);
    }
  }

  Uri _itemsUri(String playlistId) =>
      Uri.parse('$_baseUrl/playlists/$playlistId/items');

  static List<List<String>> _chunks(
    List<String> uris, [
    int size = itemsPerRequest,
  ]) => [
    for (var i = 0; i < uris.length; i += size)
      uris.sublist(i, i + size < uris.length ? i + size : uris.length),
  ];

  // ---------------------------------------------------------------------
  // Player (Spotify Connect). All of them need Premium.
  // ---------------------------------------------------------------------

  /// Devices where Spotify is open (`GET /me/player/devices`).
  Future<List<SpotifyDeviceDto>> getDevices() async {
    final json = await _getJson(Uri.parse('$_baseUrl/me/player/devices'));
    return [
      for (final d in json['devices'] as List<dynamic>? ?? const [])
        if (d is Map<String, dynamic>) SpotifyDeviceDto.fromJson(d),
    ];
  }

  /// Current player state, or null when no device is active (`204`).
  Future<SpotifyPlayerDto?> getPlayer() async {
    final response = await _client.get(Uri.parse('$_baseUrl/me/player'));
    if (response.statusCode == 204 || response.body.isEmpty) return null;
    if (response.statusCode != 200) {
      throw SpotifyApiException(response.statusCode, response.body);
    }
    return SpotifyPlayerDto.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Starts [contextUri] at [offsetPosition] on [deviceId]. Without
  /// [contextUri], resumes the current playback.
  Future<void> startPlayback({
    String? deviceId,
    String? contextUri,
    int offsetPosition = 0,
  }) {
    return _send(
      'PUT',
      _playerUri('play', {'device_id': ?deviceId}),
      body: contextUri == null
          ? null
          : {
              'context_uri': contextUri,
              'offset': {'position': offsetPosition},
            },
    );
  }

  /// Moves playback to [deviceId] and keeps it playing
  /// (`PUT /me/player`, FR-11.2).
  Future<void> transferPlayback(String deviceId) => _send(
    'PUT',
    Uri.parse('$_baseUrl/me/player'),
    body: {
      'device_ids': [deviceId],
      'play': true,
    },
  );

  Future<void> pausePlayback() => _send('PUT', _playerUri('pause'));

  Future<void> skipToNext() => _send('POST', _playerUri('next'));

  Future<void> skipToPrevious() => _send('POST', _playerUri('previous'));

  Future<void> seek(Duration position) => _send(
    'PUT',
    _playerUri('seek', {'position_ms': '${position.inMilliseconds}'}),
  );

  /// [state] is `off`, `context` or `track`.
  Future<void> setRepeat(String state) =>
      _send('PUT', _playerUri('repeat', {'state': state}));

  Future<void> setShuffle(bool state, {String? deviceId}) => _send(
    'PUT',
    _playerUri('shuffle', {'state': '$state', 'device_id': ?deviceId}),
  );

  /// Adds [uri] to the end of the user's queue (active device).
  Future<void> addToQueue(String uri) =>
      _send('POST', _playerUri('queue', {'uri': uri}));

  Uri _playerUri(String path, [Map<String, String> query = const {}]) =>
      Uri.parse('$_baseUrl/me/player/$path')
          .replace(queryParameters: query.isEmpty ? null : query);

  /// Sends a JSON request and checks for a `2xx` status.
  Future<http.Response> _send(String method, Uri uri, {Object? body}) async {
    final response = switch (method) {
      'POST' => await _client.post(
        uri,
        headers: _jsonHeaders(body),
        body: body == null ? null : jsonEncode(body),
      ),
      'DELETE' => await _client.delete(
        uri,
        headers: _jsonHeaders(body),
        body: body == null ? null : jsonEncode(body),
      ),
      _ => await _client.put(
        uri,
        headers: _jsonHeaders(body),
        body: body == null ? null : jsonEncode(body),
      ),
    };
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw SpotifyApiException(response.statusCode, response.body);
    }
    return response;
  }

  Map<String, String>? _jsonHeaders(Object? body) =>
      body == null ? null : const {'Content-Type': 'application/json'};

  /// Calls [onItem] for every object in `items`, following `next` links.
  Future<void> _forEachPage(
    Uri firstPage,
    void Function(Map<String, dynamic> item) onItem,
  ) async {
    Uri? next = firstPage;
    while (next != null) {
      final json = await _getJson(next);
      for (final item in json['items'] as List<dynamic>? ?? const []) {
        if (item is Map<String, dynamic>) onItem(item);
      }
      final nextUrl = json['next'] as String?;
      next = nextUrl == null ? null : Uri.parse(nextUrl);
    }
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw SpotifyApiException(response.statusCode, response.body);
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
