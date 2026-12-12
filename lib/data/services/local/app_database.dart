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
        await m.addColumn(appPlaylists, appPlaylists.criteria);
        await m.addColumn(appPlaylists, appPlaylists.autoUpdate);
        await m.addColumn(appPlaylists, appPlaylists.lastEvaluatedAt);
      }
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys (and cascades) unless enabled.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
