import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/domain/models/app_language.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  test("the device's language until one is chosen (FR-20.1)", () async {
    expect(await repo.getLanguage(), AppLanguage.system);
  });

  test('remembers the chosen language', () async {
    await repo.setLanguage(AppLanguage.spanish);
    expect(await repo.getLanguage(), AppLanguage.spanish);

    await repo.setLanguage(AppLanguage.english);
    expect(await repo.getLanguage(), AppLanguage.english);
  });

  test('language codes for the app locale', () {
    expect(AppLanguage.system.code, isNull);
    expect(AppLanguage.spanish.code, 'es');
    expect(AppLanguage.english.code, 'en');
  });
}
