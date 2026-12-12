import 'package:drift/drift.dart';

import '../../domain/engines/smart_rule_codec.dart';
import '../../domain/models/home_playlists_option.dart';
import '../../domain/models/levels_backup.dart';
import '../../domain/models/playlist_summary.dart';
import '../../domain/models/result.dart';
import '../../domain/models/smart_rule.dart';
import '../../domain/models/track.dart';
import '../services/local/app_database.dart';
import '../services/local/tables.dart';
import '../services/spotify/spotify_api_exception.dart';
import '../services/spotify/spotify_api_service.dart';

/// Content of a playlist read from Spotify (not cached).
typedef PlaylistContent = ({
  String name,
  String? coverUrl,
  List<Track> tracks,
  Map<String, String> artistNames,
});

/// User and app playlists: the user's Spotify playlists, the private
/// playback playlist (FR-1.6) and permanent playlists created with the app.
class PlaylistRepository {
  PlaylistRepository({required this._api, required this._db});

  final SpotifyApiService _api;
  final AppDatabase _db;

  /// Name of the private playlist where temporary lists are written.
  static const playbackPlaylistName = 'PlayTier — Playback';

  /// Id of the private playback playlist (FR-1.6).
  ///
  /// Uses the saved one; otherwise reuses a playlist of the user with
  /// [playbackPlaylistName] (e.g. after a reinstall) or creates it.
  Future<Result<String>> ensurePlaybackPlaylist() => _guard(_playbackId);

  /// Replaces the playback playlist with [uris], in order, and returns its
  /// context URI (`spotify:playlist:<id>`) to pass to
  /// `PlaybackRepository.playList()`. Duplicates are kept (weighted shuffle).
  ///
  /// If the saved playlist no longer exists, a new one is created once.
  Future<Result<String>> writePlaybackPlaylist(List<String> uris) {
    return _guard(() async {
      var id = await _playbackId();
      try {
        await _api.replacePlaylistItems(id, uris);
      } on SpotifyApiException catch (e) {
        if (e.statusCode != 404) rethrow;
        await (_db.delete(
          _db.appPlaylists,
        )..where((p) => p.id.equals(id))).go();
        id = await _playbackId(searchSpotify: false);
        await _api.replacePlaylistItems(id, uris);
      }
      return 'spotify:playlist:$id';
    });
  }

  /// Appends [uris] to the playback playlist, after what is already there
  /// (the next weighted shuffle round, FR-4.5).
  Future<Result<void>> appendToPlaybackPlaylist(List<String> uris) {
    return _guard(() async => _api.addPlaylistItems(await _playbackId(), uris));
  }

  /// Creates a real, private playlist in the user's Spotify account with
  /// [uris] in order (FR-8.2) and saves it as a permanent app playlist.
  ///
  /// With a [rule] it is a smart playlist (FR-8.3, FR-17.1): the rule is
  /// saved, and only songs added to the main playlist from now on are
  /// checked against it. [autoUpdate] off keeps the rule for later.
  Future<Result<PlaylistSummary>> createPermanent(
    String name,
    List<String> uris, {
    SmartRule? rule,
    bool autoUpdate = true,
  }) {
    return _guard(() async {
      final created = await _api.createPlaylist(
        name,
        description: 'Created with PlayTier.',
      );
      await _api.addPlaylistItems(created.id, uris);
      await _save(
        created.id,
        name,
        AppPlaylistKind.permanent,
        smart: rule == null ? null : (rule: rule, autoUpdate: autoUpdate),
      );
      return PlaylistSummary(
        id: created.id,
        name: name,
        trackCount: uris.length,
        type: PlaylistType.permanent,
      );
    });
  }

  /// Name, cover and playable tracks of a Spotify playlist, in order.

  /// Appends [uris] to the end of a playlist in Spotify ("Add music" in a
  /// permanent playlist, FR-9.4). Does not touch the main playlist.
  Future<Result<void>> addTracks(String playlistId, List<String> uris) =>
      _guard(() => _api.addPlaylistItems(playlistId, uris));

  /// Removes [uri] from a playlist in Spotify (every occurrence). Does not
  /// touch the main playlist; the caller updates what it shows.
  Future<Result<void>> removeTrack(String playlistId, String uri) =>
      _guard(() => _api.removePlaylistItems(playlistId, [uri]));

  /// Used for permanent playlists, which are not cached like the main one.
  Future<Result<PlaylistContent>> getPlaylistContent(String playlistId) {
    return _guard(() async {
      final info = await _api.getPlaylistInfo(playlistId);
      final items = await _api.getPlaylistItems(playlistId);
      return (
        name: info.name,
        coverUrl: info.imageUrl,
        tracks: [
          for (final item in items)
            Track(
              id: item.id,
              uri: item.uri,
              name: item.name,
              artistIds: [for (final a in item.artists) a.id],
              albumId: item.albumId,
              albumName: item.albumName,
              duration: Duration(milliseconds: item.durationMs),
              releaseDate: item.releaseDate,
              addedAt: item.addedAt,
              coverUrl: item.coverUrl,
            ),
        ],
        artistNames: {
          for (final item in items)
            for (final a in item.artists) a.id: a.name,
        },
      );
    });
  }

  /// Emits after a playlist is created or removed in the app (e.g. a new
  /// permanent playlist), so Home can reload its grid.
  Stream<void> watchAppPlaylistChanges() =>
      _db.select(_db.appPlaylists).watch().skip(1).map((_) {});

  /// Spotify playlists owned by the user (candidates for the main playlist).
  Future<Result<List<PlaylistSummary>>> getOwnedSpotifyPlaylists() async {
    try {
      final userId = await _api.getCurrentUserId();
      final playlists = await _api.getMyPlaylists();
      return Result.ok([
        for (final p in playlists)
          if (p.ownerId == userId)
            PlaylistSummary(
              id: p.id,
              name: p.name,
              trackCount: p.trackCount,
              type: PlaylistType.spotify,
              coverUrl: p.imageUrl,
            ),
      ]);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Playlists for the "Your playlists" grid in Home (FR-1.3).
  ///
  /// Permanent playlists created with the app first (newest first), with
  /// their cover and track count from Spotify; with
  /// [HomePlaylistsOption.includeSpotify], then the user's other Spotify
  /// playlists, without the main playlist or app playlists.
  ///
  /// A permanent playlist that is no longer in the user's library (deleted
  /// in Spotify) is hidden, but kept in the database. If Spotify cannot be
  /// reached, permanent playlists are still shown from the database.
  Future<Result<List<PlaylistSummary>>> getHomePlaylists({
    required HomePlaylistsOption option,
    String? mainPlaylistId,
  }) async {
    try {
      final appRows = await (_db.select(
        _db.appPlaylists,
      )..orderBy([(p) => OrderingTerm.desc(p.createdAt)])).get();
      final permanentRows = [
        for (final row in appRows)
          if (row.kind == AppPlaylistKind.permanent) row,
      ];

      final owned = await getOwnedSpotifyPlaylists();
      final List<PlaylistSummary> spotify;
      switch (owned) {
        case Ok(:final value):
          spotify = value;
        case Error(:final error):
          if (option == HomePlaylistsOption.includeSpotify) {
            return Result.error(error);
          }
          return Result.ok([
            for (final row in permanentRows)
              PlaylistSummary(
                id: row.id,
                name: row.name,
                trackCount: 0,
                type: PlaylistType.permanent,
              ),
          ]);
      }

      final spotifyById = {for (final p in spotify) p.id: p};
      final playlists = [
        for (final row in permanentRows)
          if (spotifyById[row.id] case final p?)
            PlaylistSummary(
              id: row.id,
              name: p.name,
              trackCount: p.trackCount,
              type: PlaylistType.permanent,
              coverUrl: p.coverUrl,
            ),
      ];

      if (option == HomePlaylistsOption.includeSpotify) {
        // App playlists include the private playback playlist: never shown.
        final hiddenIds = {for (final row in appRows) row.id, ?mainPlaylistId};
        playlists.addAll(spotify.where((p) => !hiddenIds.contains(p.id)));
      }
      return Result.ok(playlists);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Permanent playlists created with the app (levels file export,
  /// FR-3.5), oldest first.
  Future<Result<List<BackupPlaylist>>> getPermanentPlaylists() {
    return _guard(() async {
      final rows =
          await (_db.select(_db.appPlaylists)
                ..where((p) => p.kind.equalsValue(AppPlaylistKind.permanent))
                ..orderBy([(p) => OrderingTerm.asc(p.createdAt)]))
              .get();
      return [for (final row in rows) (id: row.id, name: row.name)];
    });
  }

  /// Permanent playlists with a rule (FR-17), oldest first. A rule that
  /// cannot be read is skipped.
  Future<Result<List<SmartPlaylist>>> getSmartPlaylists() {
    return _guard(() async {
      final rows =
          await (_db.select(_db.appPlaylists)
                ..where(
                  (p) =>
                      p.kind.equalsValue(AppPlaylistKind.permanent) &
                      p.criteria.isNotNull(),
                )
                ..orderBy([(p) => OrderingTerm.asc(p.createdAt)]))
              .get();
      return [
        for (final row in rows)
          if (SmartRuleCodec.fromText(row.criteria) case final rule?)
            (
              id: row.id,
              name: row.name,
              rule: rule,
              autoUpdate: row.autoUpdate,
              lastEvaluatedAt: row.lastEvaluatedAt,
            ),
      ];
    });
  }

  /// Which of [playlists] (from a levels file) still exist in the user's
  /// Spotify library, with their current name. One paged Spotify request
  /// (`/me/playlists`).
  Future<Result<List<BackupPlaylist>>> findInLibrary(
    List<BackupPlaylist> playlists,
  ) {
    return _guard(() async {
      if (playlists.isEmpty) return const <BackupPlaylist>[];
      final library = {
        for (final p in await _api.getMyPlaylists()) p.id: p.name,
      };
      return [
        for (final p in playlists)
          if (library[p.id] case final name?) (id: p.id, name: name),
      ];
    });
  }

  /// Adds [playlists] to the app's permanent playlists (Home), with their
  /// rule when [smart] has one (FR-17.6). Playlists the app already knows
  /// are left as they are. Returns how many were added.
  Future<Result<int>> addPermanentPlaylists(
    List<BackupPlaylist> playlists, {
    Map<String, BackupSmart> smart = const {},
  }) {
    return _guard(() async {
      final known = {
        for (final row in await _db.select(_db.appPlaylists).get()) row.id,
      };
      var added = 0;
      for (final p in playlists) {
        if (known.add(p.id)) {
          await _save(
            p.id,
            p.name,
            AppPlaylistKind.permanent,
            smart: smart[p.id],
          );
          added++;
        }
      }
      return added;
    });
  }

  Future<String> _playbackId({bool searchSpotify = true}) async {
    final saved =
        await (_db.select(_db.appPlaylists)
              ..where((p) => p.kind.equalsValue(AppPlaylistKind.playback))
              ..limit(1))
            .getSingleOrNull();
    if (saved != null) return saved.id;

    String? id;
    if (searchSpotify) {
      final userId = await _api.getCurrentUserId();
      final playlists = await _api.getMyPlaylists();
      id = playlists
          .where((p) => p.ownerId == userId && p.name == playbackPlaylistName)
          .firstOrNull
          ?.id;
    }
    id ??= (await _api.createPlaylist(
      playbackPlaylistName,
      description:
          'Used by PlayTier to play lists in order. '
          'Its content is replaced every time.',
    )).id;

    await _save(id, playbackPlaylistName, AppPlaylistKind.playback);
    return id;
  }

  /// Saves an app playlist. A [smart] one starts checking songs added
  /// to the main playlist from now on (FR-17.3).
  Future<void> _save(
    String id,
    String name,
    AppPlaylistKind kind, {
    BackupSmart? smart,
  }) {
    final now = DateTime.now();
    return _db
        .into(_db.appPlaylists)
        .insertOnConflictUpdate(
          AppPlaylistsCompanion.insert(
            id: id,
            name: name,
            kind: kind,
            createdAt: now,
            criteria: smart == null
                ? const Value.absent()
                : Value(SmartRuleCodec.toText(smart.rule)),
            autoUpdate: smart == null
                ? const Value.absent()
                : Value(smart.autoUpdate),
            lastEvaluatedAt: smart == null
                ? const Value.absent()
                : Value(now),
          ),
        );
  }

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Result.ok(await action());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
