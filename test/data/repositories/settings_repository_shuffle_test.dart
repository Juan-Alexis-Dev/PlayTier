import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/domain/models/shuffle_mode.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  test('shuffle by levels until a mode is chosen (as in v1.0)', () async {
    expect(await repo.getShuffleMode(), ShuffleMode.byLevels);
  });

  test('remembers the last mode (FR-4.8)', () async {
    await repo.setShuffleMode(ShuffleMode.normal);
    expect(await repo.getShuffleMode(), ShuffleMode.normal);

    await repo.setShuffleMode(ShuffleMode.byLevels);
    expect(await repo.getShuffleMode(), ShuffleMode.byLevels);
  });

  test('an unknown saved value falls back to by levels', () async {
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(key: 'shuffle_mode', value: 'smart?'),
        );
    expect(await repo.getShuffleMode(), ShuffleMode.byLevels);
  });
}
