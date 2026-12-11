import 'package:drift/drift.dart';

import '../../domain/models/like_level.dart';
import '../../domain/models/result.dart';
import '../services/local/app_database.dart';

/// Like levels 1–5 per track (FR-3).
///
/// Levels are stored only on this device. New tracks get a level 1 row
/// during sync, and removed tracks lose their level through the foreign
/// key cascade (see `LibraryRepository`). They are copied between devices
/// with a levels file (FR-3.5): [getLikedLevels] for export,
/// [countInMain] for the import summary and [replaceLevels] to apply it.
class LevelsRepository {
  LevelsRepository(this._db);

  final AppDatabase _db;

  /// Track id → like level. Tracks without a row are level 1.
  Stream<Map<String, int>> watchLevels() {
    return _db
        .select(_db.trackLevels)
        .watch()
        .map((rows) => {for (final row in rows) row.trackId: row.level});
  }

  /// Number of tracks with level 2–5 (the Liked page).
  Stream<int> watchLikedCount() {
    final count = _db.trackLevels.trackId.count();
    final query = _db.selectOnly(_db.trackLevels)
      ..addColumns([count])
      ..where(_db.trackLevels.level.isBiggerOrEqualValue(2));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  /// Level of [trackId]. A track without a row is level 1.
  Future<Result<LikeLevel>> getLevel(String trackId) async {
    try {
      final row = await (_db.select(
        _db.trackLevels,
      )..where((t) => t.trackId.equals(trackId))).getSingleOrNull();
      return Result.ok(
        row == null ? LikeLevel.defaultLevel : LikeLevel(row.level),
      );
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Saves [level] for [trackId] (insert or update).
  ///
  /// The track must be in the main playlist (`tracks` table); otherwise
  /// the foreign key fails and an error is returned.
  Future<Result<void>> setLevel(String trackId, LikeLevel level) async {
    try {
      await _db
          .into(_db.trackLevels)
          .insertOnConflictUpdate(
            TrackLevelsCompanion.insert(
              trackId: trackId,
              level: Value(level.value),
            ),
          );
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Tracks at level 2–5 (what a levels file exports), by track id.
  Future<Result<Map<String, LikeLevel>>> getLikedLevels() async {
    try {
      final rows = await (_db.select(
        _db.trackLevels,
      )..where((t) => t.level.isBiggerOrEqualValue(2))).get();
      return Result.ok({
        for (final row in rows) row.trackId: LikeLevel(row.level),
      });
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// How many of [trackIds] are in the main playlist and how many are not
  /// (skipped on import).
  Future<Result<({int inMain, int skipped})>> countInMain(
    Iterable<String> trackIds,
  ) async {
    try {
      final main = await _mainTrackIds();
      final ids = trackIds.toSet();
      final inMain = ids.where(main.contains).length;
      return Result.ok((inMain: inMain, skipped: ids.length - inMain));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Replaces every level with [levels] (FR-3.5): tracks in [levels] get
  /// their level, every other main track goes back to level 1, and tracks
  /// not in the main playlist are skipped. One transaction: all or
  /// nothing. Returns how many tracks got a level from [levels].
  Future<Result<int>> replaceLevels(Map<String, LikeLevel> levels) async {
    try {
      final applied = await _db.transaction(() async {
        final main = await _mainTrackIds();
        await _db
            .update(_db.trackLevels)
            .write(const TrackLevelsCompanion(level: Value(1)));
        final rows = [
          for (final MapEntry(:key, :value) in levels.entries)
            if (main.contains(key))
              TrackLevelsCompanion.insert(
                trackId: key,
                level: Value(value.value),
              ),
        ];
        await _db.batch(
          (batch) => batch.insertAllOnConflictUpdate(_db.trackLevels, rows),
        );
        return rows.length;
      });
      return Result.ok(applied);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  Future<Set<String>> _mainTrackIds() async {
    final query = _db.selectOnly(_db.tracks)..addColumns([_db.tracks.id]);
    final rows = await query.get();
    return {for (final row in rows) row.read(_db.tracks.id)!};
  }
}
