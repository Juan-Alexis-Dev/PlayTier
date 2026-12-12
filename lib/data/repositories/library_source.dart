import '../../domain/models/main_playlist.dart';
import '../../l10n/app_text.dart';
import '../services/spotify/dto/spotify_playlist_item_dto.dart';
import '../services/spotify/spotify_api_exception.dart';
import '../services/spotify/spotify_api_service.dart';
import 'liked_songs_access_exception.dart';

/// Name, cover and version of the main playlist. [version] changes when
/// its content changes: the playlist's `snapshot_id`, or a signature of
/// Liked Songs (FR-16.3).
typedef SourceInfo = ({String name, String? coverUrl, String? version});

/// Where the main playlist lives in Spotify (FR-16): a playlist, or the
/// user's Liked Songs. `LibraryRepository` reads, adds and removes through
/// it, so the rest of the app does not see the difference.
abstract interface class LibrarySource {
  /// The main playlist id saved in settings, also the key in `sync_state`.
  String get id;

  /// New songs go first (Liked Songs) instead of last (a playlist).
  bool get newestFirst;

  /// One cheap call (FR-2.2, FR-16.3).
  Future<SourceInfo> info();

  /// Every playable track, in Spotify's order: 1 call per 50 tracks.
  Future<List<SpotifyPlaylistItemDto>> items();

  /// Adds [uris] and returns the new [SourceInfo.version], or null when
  /// Spotify did not give one.
  Future<String?> add(List<String> uris);

  /// Removes [uris] and returns the new version, or null.
  Future<String?> remove(List<String> uris);
}

/// The source for the saved main playlist [id].
LibrarySource librarySourceFor(String id, SpotifyApiService api) =>
    MainPlaylist.isLikedSongs(id)
    ? LikedSongsSource(api)
    : PlaylistSource(api, id);

/// A regular Spotify playlist owned by the user (as in v1.0).
class PlaylistSource implements LibrarySource {
  PlaylistSource(this._api, this.id);

  final SpotifyApiService _api;

  @override
  final String id;

  @override
  bool get newestFirst => false;

  @override
  Future<SourceInfo> info() async {
    final info = await _api.getPlaylistInfo(id);
    return (name: info.name, coverUrl: info.imageUrl, version: info.snapshotId);
  }

  @override
  Future<List<SpotifyPlaylistItemDto>> items() => _api.getPlaylistItems(id);

  @override
  Future<String?> add(List<String> uris) => _api.addPlaylistItems(id, uris);

  @override
  Future<String?> remove(List<String> uris) =>
      _api.removePlaylistItems(id, uris);
}

/// The user's Liked Songs (FR-16). It has no `snapshot_id`: its version is
/// the number of songs plus when the newest was liked, read with one call
/// (`limit=1`). Liking or unliking any song changes one of the two.
class LikedSongsSource implements LibrarySource {
  LikedSongsSource(this._api);

  final SpotifyApiService _api;

  @override
  String get id => MainPlaylist.likedSongsId;

  @override
  bool get newestFirst => true;

  @override
  Future<SourceInfo> info() => _guard(() async {
    final summary = await _api.getSavedTracksSummary();
    return (
      name: AppText.current.likedSongs,
      coverUrl: null,
      version: versionOf(summary.total, summary.newestAddedAt),
    );
  });

  @override
  Future<List<SpotifyPlaylistItemDto>> items() => _guard(_api.getSavedTracks);

  /// Saves, then reads the new version (1 + 1 call): the next check then
  /// does not download everything again.
  @override
  Future<String?> add(List<String> uris) => _guard(() async {
    await _api.saveToLibrary(uris);
    return (await info()).version;
  });

  @override
  Future<String?> remove(List<String> uris) => _guard(() async {
    await _api.removeFromLibrary(uris);
    return (await info()).version;
  });

  /// `liked:<total>:<newest added_at>`.
  static String versionOf(int total, DateTime? newestAddedAt) =>
      'liked:$total:${newestAddedAt?.toUtc().toIso8601String() ?? '-'}';

  /// A 403 means the session lacks the library scopes (FR-16.2).
  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on SpotifyApiException catch (e) {
      if (e.statusCode == 403) throw LikedSongsAccessException(e.statusCode);
      rethrow;
    }
  }
}
