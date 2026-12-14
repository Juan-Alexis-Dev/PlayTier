import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Local SQLite database (drift).
///
/// After changing a table, bump [schemaVersion], add the step in
/// [migration] and regenerate:
///
/// ```bash
/// dart run build_runner build
/// ```
@DriftDatabase(
  tables: [
    Tracks,
    Artists,
    TrackArtists,
    ArtistGenres,
    TrackLevels,
    SyncState,
    LyricsCache,
    Palettes,
    Settings,
    AppPlaylists,
    DiscoverMatches,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the app database file. Pass an [executor] in tests
  /// (e.g. `NativeDatabase.memory()`).
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'playtier'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // Version 1: create every table.
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // Version 2 (v0.6.1): Discover match cache (FR-10.9).
      if (from < 2) await m.createTable(discoverMatches);
      // Version 3 (v1.1): track covers are now the 300 px image (NFR-11).
      // Forgetting the synced snapshot makes the next launch download the
      // main playlist once, which rewrites every `cover_url`. Tracks and
      // levels are kept (the sync upserts them).
      if (from < 3) await delete(syncState).go();
      // Version 4 (v1.3): smart playlists keep their rule (FR-17.1).
      // Existing permanent playlists stay as they are: no rule.
      if (from < 4) {
        await _addMissingColumn(m, appPlaylists, appPlaylists.criteria);
        await _addMissingColumn(m, appPlaylists, appPlaylists.autoUpdate);
        await _addMissingColumn(m, appPlaylists, appPlaylists.lastEvaluatedAt);
      }
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys (and cascades) unless enabled.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Adds [column] to [table] unless it is already there. Migrations are
  /// not one transaction: if a previous upgrade stopped half way, the file
  /// can have the new columns with the old `user_version`, and adding them
  /// again ("duplicate column name") would stop the app from opening.
  Future<void> _addMissingColumn(
    Migrator m,
    TableInfo<Table, Object?> table,
    GeneratedColumn<Object> column,
  ) async {
    final columns = await customSelect(
      'PRAGMA table_info("${table.actualTableName}")',
    ).get();
    if (columns.any((row) => row.read<String>('name') == column.name)) return;
    await m.addColumn(table, column);
  }
}
