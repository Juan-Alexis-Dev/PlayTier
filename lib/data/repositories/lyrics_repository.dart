import 'package:drift/drift.dart';

import '../../domain/engines/lrc_parser.dart';
import '../../domain/models/lyrics.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/result.dart';
import '../services/local/app_database.dart';
import '../services/lrclib/lrclib_service.dart';

/// Lyrics of a track (FR-13): `lyrics_cache` → LRCLIB → `LrcParser`.
///
/// LRCLIB is asked with `/api/get` first and `/api/search` as fallback.
/// Every answer is cached by track id, misses included (both lyrics null)
/// so a track without lyrics is not queried on every open. Hits never
/// expire; misses are retried after [missTtl], because new songs get
/// lyrics later. Errors (offline, timeout) are not cached.
class LyricsRepository {
  LyricsRepository({
    required this._db,
    required this._lrcLib,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final LrcLibService _lrcLib;
  final DateTime Function() _clock;

  /// How long a "no lyrics" answer is trusted.
  static const missTtl = Duration(days: 7);

  /// Search results whose duration differs more than this are another
  /// version of the song.
  static const maxDurationDiff = Duration(seconds: 3);

  /// Lookups in progress, so a quick reopen shares one request.
  final Map<String, Future<Result<Lyrics?>>> _inFlight = {};

  /// Lyrics of the track in [state]: synced when LRCLIB has them, plain
  /// otherwise, or null when there are none.
  Future<Result<Lyrics?>> get(PlaybackState state) {
    final id = state.trackId;
    // Block body: `=> _inFlight.remove(id)` would return this same future,
    // and whenComplete would wait for itself forever.
    return _inFlight[id] ??= _get(state).whenComplete(() {
      _inFlight.remove(id);
    });
  }

  Future<Result<Lyrics?>> _get(PlaybackState state) async {
    try {
      final cached = await (_db.select(
        _db.lyricsCache,
      )..where((c) => c.trackId.equals(state.trackId))).getSingleOrNull();
      if (cached != null && !_expiredMiss(cached)) {
        return Result.ok(_toLyrics(cached.syncedLyrics, cached.plainLyrics));
      }

      final record = await _fetch(state);
      await _db
          .into(_db.lyricsCache)
          .insertOnConflictUpdate(
            LyricsCacheCompanion.insert(
              trackId: state.trackId,
              syncedLyrics: Value(record?.syncedLyrics),
              plainLyrics: Value(record?.plainLyrics),
              fetchedAt: _clock(),
            ),
          );
      return Result.ok(_toLyrics(record?.syncedLyrics, record?.plainLyrics));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  bool _expiredMiss(LyricsCacheRow row) =>
      row.syncedLyrics == null &&
      row.plainLyrics == null &&
      _clock().difference(row.fetchedAt) > missTtl;

  /// Best LRCLIB record with lyrics, or null.
  Future<LrcLibRecord?> _fetch(PlaybackState state) async {
    if (state.artistNames.isEmpty) return null;
    final artist = state.artistNames.first;

    final exact = await _lrcLib.get(
      track: state.trackName,
      artist: artist,
      album: state.albumName,
      duration: state.duration,
    );
    if (exact != null && _hasLyrics(exact)) return exact;

    final results = await _lrcLib.search(
      track: state.trackName,
      artist: artist,
    );
    return bestMatch(results, state.duration);
  }

  /// First search result with synced lyrics and a close duration, else the
  /// first with plain lyrics and a close duration. Results without a
  /// duration are skipped (they may be another version).
  static LrcLibRecord? bestMatch(
    List<LrcLibRecord> results,
    Duration duration,
  ) {
    final close = [
      for (final r in results)
        if (_hasLyrics(r) &&
            r.duration != null &&
            (r.duration! - duration).abs() <= maxDurationDiff)
          r,
    ];
    for (final r in close) {
      if (r.syncedLyrics != null) return r;
    }
    return close.isEmpty ? null : close.first;
  }

  static bool _hasLyrics(LrcLibRecord r) =>
      r.syncedLyrics != null || r.plainLyrics != null;

  /// Synced when the LRC has timed lines, else plain, else null.
  static Lyrics? _toLyrics(String? synced, String? plain) {
    if (synced != null) {
      final lines = LrcParser.parse(synced);
      if (lines.isNotEmpty) return Lyrics.synced(lines);
    }
    if (plain != null && plain.trim().isNotEmpty) {
      return Lyrics.plain(plain.trim());
    }
    return null;
  }
}
