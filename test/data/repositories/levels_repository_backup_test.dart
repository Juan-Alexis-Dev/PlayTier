import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/domain/models/like_level.dart';
import 'package:playtier/domain/models/result.dart';

void main() {
  late AppDatabase db;
  late LevelsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LevelsRepository(db);
  });
  tearDown(() => db.close());

  /// Main track [id] with a level row (as sync creates them).
  Future<void> insertTrack(String id, {int level = 1}) async {
    await db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            id: id,
            uri: 'spotify:track:$id',
            name: 'Track $id',
            albumId: 'album1',
            albumName: 'Album',
            durationMs: 180000,
            position: 0,
          ),
        );
    await db
        .into(db.trackLevels)
        .insert(TrackLevelsCompanion.insert(trackId: id, level: Value(level)));
  }

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };

  Future<Map<String, int>> levels() => repo.watchLevels().first;

  test('getLikedLevels returns only levels 2–5', () async {
    await insertTrack('a', level: 1);
    await insertTrack('b', level: 4);
    await insertTrack('c', level: 2);

    expect(ok(await repo.getLikedLevels()), {
      'b': LikeLevel(4),
      'c': LikeLevel(2),
    });
  });

  test('countInMain splits ids in and out of the main playlist', () async {
    await insertTrack('a');
    await insertTrack('b');

    expect(ok(await repo.countInMain(['a', 'b', 'x', 'a'])), (
      inMain: 2,
      skipped: 1,
    ));
  });

  group('replaceLevels', () {
    test('file levels win, other main tracks go back to 1', () async {
      await insertTrack('a', level: 5);
      await insertTrack('b', level: 3);
      await insertTrack('c', level: 1);

      final applied = ok(
        await repo.replaceLevels({'c': LikeLevel(4), 'a': LikeLevel(2)}),
      );

      expect(applied, 2);
      expect(await levels(), {'a': 2, 'b': 1, 'c': 4});
    });

    test('tracks not in the main playlist are skipped', () async {
      await insertTrack('a');

      final applied = ok(
        await repo.replaceLevels({'a': LikeLevel(3), 'gone': LikeLevel(5)}),
      );

      expect(applied, 1);
      expect(await levels(), {'a': 3});
    });

    test('a main track without a level row gets one', () async {
      await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              id: 'norow',
              uri: 'spotify:track:norow',
              name: 'No row',
              albumId: 'album1',
              albumName: 'Album',
              durationMs: 1000,
              position: 0,
            ),
          );

      ok(await repo.replaceLevels({'norow': LikeLevel(5)}));
      expect(await levels(), {'norow': 5});
    });

    test('an empty file resets every level to 1', () async {
      await insertTrack('a', level: 5);
      await insertTrack('b', level: 2);

      expect(ok(await repo.replaceLevels(const {})), 0);
      expect(await levels(), {'a': 1, 'b': 1});
      expect(await repo.watchLikedCount().first, 0);
    });
  });
}
