import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/domain/models/sort_option.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  const byTitle = SortOption(SortField.title, SortDirection.descending);

  test('no saved sort: the playlist order (null)', () async {
    expect(await repo.getPlaylistSort('main'), isNull);
  });

  test('each playlist keeps its own sort (FR-5.6)', () async {
    await repo.setPlaylistSort('main', byTitle);
    await repo.setPlaylistSort('genre:rock', SortOption.defaultOption);

    expect(await repo.getPlaylistSort('main'), byTitle);
    expect(await repo.getPlaylistSort('genre:rock'), SortOption.defaultOption);
    expect(await repo.getPlaylistSort('artist:a1'), isNull);
  });

  test('null goes back to the playlist order and removes the row', () async {
    await repo.setPlaylistSort('main', byTitle);
    await repo.setPlaylistSort('main', null);

    expect(await repo.getPlaylistSort('main'), isNull);
    expect(await db.select(db.settings).get(), isEmpty);
  });

  test('an unknown saved value is ignored', () async {
    await db
        .into(db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(key: 'playlist_sort:main', value: 'mood:up'),
        );
    expect(await repo.getPlaylistSort('main'), isNull);
  });
}
