import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/domain/models/app_theme_mode.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  test("the device's mode until one is chosen (FR-15.1)", () async {
    expect(await repo.getThemeMode(), AppThemeMode.system);
  });

  test('remembers the chosen mode', () async {
    await repo.setThemeMode(AppThemeMode.light);
    expect(await repo.getThemeMode(), AppThemeMode.light);

    await repo.setThemeMode(AppThemeMode.dark);
    expect(await repo.getThemeMode(), AppThemeMode.dark);
  });
}
