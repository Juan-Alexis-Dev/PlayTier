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

  test('"Not interested" tracks are kept (FR-19.3)', () async {
    expect(await repo.getDismissedSuggestions(), isEmpty);

    await repo.addDismissedSuggestion('t1');
    await repo.addDismissedSuggestion('t2');
    await repo.addDismissedSuggestion('t1');

    expect(await repo.getDismissedSuggestions(), {'t1', 't2'});
  });
}
