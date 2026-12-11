import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/domain/models/home_playlists_option.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });
  tearDown(() => db.close());

  test('watchHomeSettings emits now and on id/option changes only', () async {
    final events = <({String? mainPlaylistId, HomePlaylistsOption option})>[];
    final sub = repo.watchHomeSettings().listen(events.add);
    addTearDown(sub.cancel);
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 20));

    await settle();
    await repo.setMainPlaylistId('m1');
    await settle();
    // Other keys (and the same values again) do not emit.
    await repo.setMainPlaylistInfo(name: 'Main');
    await repo.setMainPlaylistId('m1');
    await settle();
    await repo.setHomePlaylistsOption(HomePlaylistsOption.includeSpotify);
    await settle();

    expect(events, [
      (mainPlaylistId: null, option: HomePlaylistsOption.appOnly),
      (mainPlaylistId: 'm1', option: HomePlaylistsOption.appOnly),
      (mainPlaylistId: 'm1', option: HomePlaylistsOption.includeSpotify),
    ]);
  });
}
