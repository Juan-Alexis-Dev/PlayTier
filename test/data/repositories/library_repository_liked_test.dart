import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/library_source.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/spotify/dto/spotify_artist_dto.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_dto.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_item_dto.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/models/main_playlist.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/track.dart';

class MockApi extends Mock implements SpotifyApiService {}

class MockSettings extends Mock implements SettingsRepository {}

SpotifyPlaylistItemDto item(String id) => SpotifyPlaylistItemDto(
  id: id,
  uri: 'spotify:track:$id',
  name: 'Song $id',
  durationMs: 1000,
  albumId: 'al',
  albumName: 'Album',
  artists: const [SpotifyArtistDto(id: 'a1', name: 'Muse')],
  addedAt: DateTime.utc(2026, 12, 1),
);

final newest = DateTime.utc(2026, 12, 10);

/// Liked Songs as the main playlist (FR-16): read, change detection, add,
/// remove, and switching to and from a playlist keeps the levels.
void main() {
  late AppDatabase db;
  late MockApi api;
  late MockSettings settings;
  late LibraryRepository repo;
  late String mainId;

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    api = MockApi();
    settings = MockSettings();
    repo = LibraryRepository(
      api: api,
      db: db,
      settings: settings,
      addSyncRetries: const [],
    );
    mainId = MainPlaylist.likedSongsId;
    when(settings.getMainPlaylistId).thenAnswer((_) async => mainId);
    when(
      () => settings.setMainPlaylistInfo(
        name: any(named: 'name'),
        coverUrl: any(named: 'coverUrl'),
      ),
    ).thenAnswer((_) async {});
    when(() => api.getSavedTracksSummary())
        .thenAnswer((_) async => (total: 2, newestAddedAt: newest));
    when(() => api.getSavedTracks())
        .thenAnswer((_) async => [item('t1'), item('t2')]);
    when(() => api.saveToLibrary(any())).thenAnswer((_) async {});
    when(() => api.removeFromLibrary(any())).thenAnswer((_) async {});
  });
  tearDown(() => db.close());

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };

  Future<List<String>> localIds() async => [
    for (final t in await repo.watchTracks().first) t.id,
  ];

  Future<Map<String, int>> levels() async => {
    for (final row in await db.select(db.trackLevels).get())
      row.trackId: row.level,
  };

  test('downloads Liked Songs, then 1 call while nothing changes', () async {
    expect(ok(await repo.syncIfChanged()), isTrue);
    expect(await localIds(), ['t1', 't2']);

    expect(ok(await repo.syncIfChanged()), isFalse);
    verify(() => api.getSavedTracks()).called(1);
    verify(() => api.getSavedTracksSummary()).called(2);
    verifyNever(() => api.getPlaylistInfo(any()));
  });

  test('a new like is a change: everything is read again', () async {
    await repo.syncIfChanged();
    when(() => api.getSavedTracksSummary()).thenAnswer(
      (_) async =>
          (total: 3, newestAddedAt: newest.add(const Duration(hours: 1))),
    );
    when(() => api.getSavedTracks())
        .thenAnswer((_) async => [item('t3'), item('t1'), item('t2')]);

    expect(ok(await repo.syncIfChanged()), isTrue);
    expect(await localIds(), ['t3', 't1', 't2']);
  });

  test(
    'add saves to the library and puts the song first, no download',
    () async {
      await repo.syncIfChanged();
      when(() => api.getSavedTracksSummary()).thenAnswer(
        (_) async =>
            (total: 3, newestAddedAt: newest.add(const Duration(hours: 1))),
      );
      const track = Track(
        id: 't9',
        uri: 'spotify:track:t9',
        name: 'New',
        artistIds: ['a1'],
        albumId: 'al',
        albumName: 'Album',
        duration: Duration(seconds: 1),
      );

      ok(await repo.addToMain(track.uri, track: track, artistNames: ['Muse']));

      verify(() => api.saveToLibrary(['spotify:track:t9'])).called(1);
      expect(await localIds(), ['t9', 't1', 't2']);
      // The new version was stored: the next check does not download.
      expect(ok(await repo.syncIfChanged()), isFalse);
      verify(() => api.getSavedTracks()).called(1);
    },
  );

  test('remove unlikes the song and drops it locally', () async {
    await repo.syncIfChanged();
    final t1 = (await repo.watchTracks().first).first;

    ok(await repo.removeFromMain(t1));

    verify(() => api.removeFromLibrary(['spotify:track:t1'])).called(1);
    expect(await localIds(), ['t2']);
  });

  test('switching between a playlist and Liked Songs keeps shared levels '
      '(FR-16.6)', () async {
    // Start with a playlist: t1, t2.
    mainId = 'main1';
    when(() => api.getPlaylistInfo('main1')).thenAnswer(
      (_) async => const SpotifyPlaylistDto(
        id: 'main1',
        name: 'Mine',
        ownerId: 'me',
        trackCount: 2,
        snapshotId: 's1',
      ),
    );
    when(() => api.getPlaylistItems('main1'))
        .thenAnswer((_) async => [item('t1'), item('t2')]);
    await repo.syncIfChanged(force: true);
    await (db.update(db.trackLevels)..where((l) => l.trackId.equals('t1')))
        .write(const TrackLevelsCompanion(level: Value(5)));

    // Liked Songs: t1 and t3.
    mainId = MainPlaylist.likedSongsId;
    when(() => api.getSavedTracks())
        .thenAnswer((_) async => [item('t1'), item('t3')]);
    await repo.syncIfChanged(force: true);
    expect(await levels(), {'t1': 5, 't3': 1});

    // Back to the playlist.
    mainId = 'main1';
    await repo.syncIfChanged(force: true);
    expect(await levels(), {'t1': 5, 't2': 1});
  });

  test('the version is what the source says', () async {
    final source = librarySourceFor(MainPlaylist.likedSongsId, api);
    expect(
      (await source.info()).version,
      LikedSongsSource.versionOf(2, newest),
    );
  });
}
