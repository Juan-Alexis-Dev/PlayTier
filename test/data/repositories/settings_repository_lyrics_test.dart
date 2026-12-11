import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  test('lyrics are on by default', () async {
    expect(await repo.isLyricsEnabled(), isTrue);
  });

  test('saves the lyrics option', () async {
    await repo.setLyricsEnabled(false);
    expect(await repo.isLyricsEnabled(), isFalse);

    await repo.setLyricsEnabled(true);
    expect(await repo.isLyricsEnabled(), isTrue);
  });
}
