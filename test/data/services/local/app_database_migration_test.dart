import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/services/local/app_database.dart';

/// Upgrades a database file from an older `schemaVersion`.
///
/// The file is created with the current schema, columns added later are
/// dropped, and it is marked as an older version (`PRAGMA user_version`),
/// so opening it again runs `onUpgrade` from that version.
void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('playtier_migration');
    file = File('${dir.path}/db.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> seedAsVersion(int version, {bool keepNewColumns = false}) async {
    final db = AppDatabase(NativeDatabase(file));
    await db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            id: 't1',
            uri: 'spotify:track:t1',
            name: 'Uprising',
            albumId: 'al1',
            albumName: 'The Resistance',
            durationMs: 300000,
            position: 0,
            coverUrl: const Value('https://img/640'),
          ),
        );
    await db
        .into(db.trackLevels)
        .insert(
          TrackLevelsCompanion.insert(trackId: 't1', level: const Value(4)),
        );
    await db
        .into(db.syncState)
        .insert(
          SyncStateCompanion.insert(
            playlistId: 'main1',
            snapshotId: 's1',
            lastSyncedAt: DateTime(2026, 12, 1),
          ),
        );
    await db.customStatement(
      "INSERT INTO app_playlists (id, name, kind, created_at) "
      "VALUES ('p1', 'Rock', 'permanent', 0)",
    );
    // Before schema 4 app playlists had no smart columns (FR-17).
    if (version < 4 && !keepNewColumns) {
      for (final column in ['criteria', 'auto_update', 'last_evaluated_at']) {
        await db.customStatement(
          'ALTER TABLE app_playlists DROP COLUMN $column',
        );
      }
    }
    await db.customStatement('PRAGMA user_version = $version');
    await db.close();
  }

  test(
    'v2 → v3 forgets the synced snapshot and keeps tracks and levels',
    () async {
      await seedAsVersion(2);

      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);

      expect(await db.select(db.syncState).get(), isEmpty);
      final track = await db.select(db.tracks).getSingle();
      expect(track.id, 't1');
      final level = await db.select(db.trackLevels).getSingle();
      expect(level.level, 4);
    },
  );

  test('v3 → v4 adds the smart playlist columns; permanent playlists '
      'stay without a rule', () async {
    await seedAsVersion(3);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final row = await db.select(db.appPlaylists).getSingle();
    expect(row.id, 'p1');
    expect(row.criteria, isNull);
    expect(row.autoUpdate, isFalse);
    expect(row.lastEvaluatedAt, isNull);
    final track = await db.select(db.tracks).getSingle();
    expect(track.id, 't1');
  });

  test('a new database starts at the current version', () async {
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, db.schemaVersion);
    expect(db.schemaVersion, 4);
  });

  test('a half-done upgrade (new columns, old version) still opens', () async {
    // E.g. an earlier v2 → v4 upgrade stopped after adding the columns.
    await seedAsVersion(2, keepNewColumns: true);

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final playlist = await db.select(db.appPlaylists).getSingle();
    expect(playlist.id, 'p1');
    expect(playlist.criteria, isNull);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 4);
    expect((await db.select(db.trackLevels).getSingle()).level, 4);
  });
}
