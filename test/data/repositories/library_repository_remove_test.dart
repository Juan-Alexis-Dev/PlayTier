import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_dto.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/track.dart';

class MockApi extends Mock implements SpotifyApiService {}

class MockSettings extends Mock implements SettingsRepository {}

const song = Track(
  id: 't1',
  uri: 'spotify:track:t1',
  name: 'Song',
  artistIds: ['a1'],
  albumId: 'al',
  albumName: 'Album',
  duration: Duration(seconds: 1),
);

/// Removing a track from the main playlist (FR-2.4): Spotify first, then
/// the local copy (track, level, artist links) and the new snapshot, with
/// no download.
void main() {
  late AppDatabase db;
  late MockApi api;
  late MockSettings settings;
  late LibraryRepository repo;

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    api = MockApi();
    settings = MockSettings();
    repo = LibraryRepository(
      api: api,
      db: db,
      settings: settings,
      addSyncRetries: const [],
    );
    when(settings.getMainPlaylistId).thenAnswer((_) async => 'main1');
    when(() => api.removePlaylistItems(any(), any()))
        .thenAnswer((_) async => 's2');

    // Local copy: two tracks, t1 with level 4 and an artist link.
    await db.batch((b) {
      b.insertAll(db.artists, [
        ArtistsCompanion.insert(id: 'a1', name: 'Muse'),
      ]);
      b.insertAll(db.tracks, [
        for (final (i, id) in ['t1', 't2'].indexed)
          TracksCompanion.insert(
            id: id,
            uri: 'spotify:track:$id',
            name: 'Song $id',
            albumId: 'al',
            albumName: 'Album',
            durationMs: 1000,
            position: i,
          ),
      ]);
      b.insertAll(db.trackArtists, [
        for (final id in ['t1', 't2'])
          TrackArtistsCompanion.insert(
            trackId: id,
            artistId: 'a1',
            position: 0,
          ),
      ]);
      b.insertAll(db.trackLevels, [
        TrackLevelsCompanion.insert(trackId: 't1', level: const Value(4)),
        TrackLevelsCompanion.insert(trackId: 't2'),
      ]);
      b.insert(
        db.syncState,
        SyncStateCompanion.insert(
          playlistId: 'main1',
          snapshotId: 's1',
          lastSyncedAt: DateTime(2026),
        ),
      );
    });
  });
  tearDown(() => db.close());

  Future<List<String>> levelIds() async => [
    for (final r in await db.select(db.trackLevels).get()) r.trackId,
  ];

  Future<List<String>> linkIds() async => [
    for (final r in await db.select(db.trackArtists).get()) r.trackId,
  ];

  test('removes it in Spotify and locally, with its level', () async {
    expect(await repo.removeFromMain(song), isA<Ok<void>>());

    verify(() => api.removePlaylistItems('main1', ['spotify:track:t1']))
        .called(1);
    final tracks = await db.select(db.tracks).get();
    expect([for (final t in tracks) t.id], ['t2']);
    expect(await levelIds(), ['t2']);
    expect(await linkIds(), ['t2']);
  });

  test('stores the new snapshot: the next sync downloads nothing', () async {
    await repo.removeFromMain(song);

    final state = await db.select(db.syncState).getSingle();
    expect(state.snapshotId, 's2');

    when(
      () => settings.setMainPlaylistInfo(
        name: any(named: 'name'),
        coverUrl: any(named: 'coverUrl'),
      ),
    ).thenAnswer((_) async {});
    when(() => api.getPlaylistInfo(any())).thenAnswer(
      (_) async => const SpotifyPlaylistDto(
        id: 'main1',
        name: 'Main',
        ownerId: 'me',
        trackCount: 1,
        snapshotId: 's2',
      ),
    );
    await repo.syncIfChanged();
    verifyNever(() => api.getPlaylistItems(any()));
  });

  test('a Spotify error keeps the local copy', () async {
    when(() => api.removePlaylistItems(any(), any()))
        .thenThrow(Exception('offline'));

    expect(await repo.removeFromMain(song), isA<Error<void>>());
    expect(await db.select(db.tracks).get(), hasLength(2));
    expect(await levelIds(), containsAll(['t1', 't2']));
  });

  test('without a main playlist returns an error', () async {
    when(settings.getMainPlaylistId).thenAnswer((_) async => null);

    expect(await repo.removeFromMain(song), isA<Error<void>>());
    verifyNever(() => api.removePlaylistItems(any(), any()));
  });
}
