import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/services/local/app_database.dart';

/// Upgrades a database file from an older `schemaVersion`.
///
/// The file is created with the current schema, then marked as an older
/// version (`PRAGMA user_version`), so opening it again runs `onUpgrade`
/// from that version.
void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('playtier_migration');
    file = File('${dir.path}/db.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> seedAsVersion(int version) async {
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

  test('a new database starts at the current version', () async {
    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, db.schemaVersion);
    expect(db.schemaVersion, 3);
  });
}
