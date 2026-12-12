import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../domain/engines/smart_playlist_planner.dart';
import '../../domain/models/result.dart';
import '../../domain/models/smart_rule.dart';
import '../../domain/models/track.dart';
import '../services/local/app_database.dart';
import 'levels_repository.dart';
import 'library_repository.dart';
import 'playlist_repository.dart';

/// Songs added to a smart playlist by one check (FR-17.5 notice).
typedef SmartAddition = ({String playlistId, String name, int count});

/// Keeps smart playlists up to date (FR-17.2): new songs of the main
/// playlist that match a playlist's rule are added to it in Spotify.
///
/// It checks after the local copy changes: a sync or an "add to main"
/// (tracks) and genre enrichment (artists, genres), which arrives later
/// than the sync (FR-2.5). Changes are gathered for [settle] first, so a
/// sync or an enrichment run triggers one check. Checking reads only the
/// database; Spotify is called only to add songs, 1 request per 100 songs
/// per playlist.
///
/// Removing a song from the main playlist does not remove it from smart
/// playlists (FR-17.4).
class SmartPlaylistRepository {
  SmartPlaylistRepository({
    required this._db,
    required this._library,
    required this._levels,
    required this._playlists,
    this._loggedIn,
    this.settle = const Duration(seconds: 3),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final LibraryRepository _library;
  final LevelsRepository _levels;
  final PlaylistRepository _playlists;
  final ValueListenable<bool>? _loggedIn;
  final DateTime Function() _clock;

  /// Quiet time after the last change before checking.
  final Duration settle;

  final _additions = StreamController<SmartAddition>.broadcast();
  StreamSubscription<void>? _changes;
  Timer? _timer;
  Future<void>? _running;
  bool _again = false;

  /// One event per playlist that got songs, for a short notice.
  Stream<SmartAddition> get additions => _additions.stream;

  /// Starts checking after every change of the local library, and once
  /// now (e.g. playlists imported or genres found while the app was
  /// closed). Call once.
  void start() {
    if (_changes != null) return;
    _schedule();
    _changes = _db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            _db.tracks,
            _db.artists,
            _db.artistGenres,
          ]),
        )
        .listen((_) => _schedule());
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(settle, () => unawaited(checkAll()));
  }

  /// Checks every smart playlist that adds songs automatically. A call
  /// while a check runs makes one more check after it.
  Future<void> checkAll() {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    return _running = _checkAll().whenComplete(() {
      _running = null;
      if (_again) {
        _again = false;
        unawaited(checkAll());
      }
    });
  }

  Future<void> _checkAll() async {
    // Adding needs Spotify: wait for the login (the next change checks).
    if (!(_loggedIn?.value ?? true)) return;
    try {
      final smart = switch (await _playlists.getSmartPlaylists()) {
        Ok(:final value) => [
          for (final p in value)
            if (p.autoUpdate) p,
        ],
        Error() => const <SmartPlaylist>[],
      };
      if (smart.isEmpty) return;

      final tracks = await _library.watchTracks().first;
      final genres = await _library.watchArtistGenres().first;
      final levels = await _levels.watchLevels().first;
      final pending = {
        for (final row in await (_db.select(
          _db.artists,
        )..where((a) => a.genresFetchedAt.isNull())).get())
          row.id,
      };

      for (final playlist in smart) {
        await _check(
          playlist,
          tracks: tracks,
          genres: genres,
          levels: levels,
          pending: pending,
        );
      }
    } on Exception catch (e) {
      debugPrint('Smart playlists not checked: $e');
    }
  }

  Future<void> _check(
    SmartPlaylist playlist, {
    required List<Track> tracks,
    required Map<String, List<String>> genres,
    required Map<String, int> levels,
    required Set<String> pending,
  }) async {
    final plan = SmartPlaylistPlanner.plan(
      rule: playlist.rule,
      tracks: tracks,
      checkedSince: playlist.lastEvaluatedAt,
      now: _clock(),
      genresByArtist: genres,
      levels: levels,
      pendingArtistIds: pending,
    );
    final checkedUpTo = plan.checkedUpTo;
    if (checkedUpTo == null) return;

    if (plan.toAdd.isNotEmpty) {
      final added = await _playlists.addTracks(playlist.id, [
        for (final t in plan.toAdd) t.uri,
      ]);
      if (added case Error(:final error)) {
        // Not marked as checked: the same songs are tried next time.
        debugPrint('Smart playlist ${playlist.id} not updated: $error');
        return;
      }
    }
    await (_db.update(_db.appPlaylists)
          ..where((p) => p.id.equals(playlist.id)))
        .write(AppPlaylistsCompanion(lastEvaluatedAt: Value(checkedUpTo)));
    if (plan.toAdd.isNotEmpty) {
      _additions.add((
        playlistId: playlist.id,
        name: playlist.name,
        count: plan.toAdd.length,
      ));
    }
  }

  Future<void> dispose() async {
    _timer?.cancel();
    await _changes?.cancel();
    await _additions.close();
  }
}
