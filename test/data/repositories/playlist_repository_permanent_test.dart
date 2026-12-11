import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/local/tables.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_dto.dart';
import 'package:playtier/data/services/spotify/spotify_api_exception.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/models/result.dart';

class MockSpotify extends Mock implements SpotifyApiService {}

SpotifyPlaylistDto dto(String id, String name) =>
    SpotifyPlaylistDto(id: id, name: name, ownerId: 'me', trackCount: 10);

void main() {
  late AppDatabase db;
  late MockSpotify api;
  late PlaylistRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    api = MockSpotify();
    repo = PlaylistRepository(api: api, db: db);
  });
  tearDown(() => db.close());

  Future<void> save(String id, String name, AppPlaylistKind kind, int day) => db
      .into(db.appPlaylists)
      .insert(
        AppPlaylistsCompanion.insert(
          id: id,
          name: name,
          kind: kind,
          createdAt: DateTime(2026, 11, day),
        ),
      );

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };

  test('getPermanentPlaylists: only permanent ones, oldest first', () async {
    await save('p2', 'Second', AppPlaylistKind.permanent, 20);
    await save('pb', 'PlayTier — Playback', AppPlaylistKind.playback, 1);
    await save('p1', 'First', AppPlaylistKind.permanent, 10);

    expect(ok(await repo.getPermanentPlaylists()), [
      (id: 'p1', name: 'First'),
      (id: 'p2', name: 'Second'),
    ]);
  });

  group('findInLibrary', () {
    test('keeps playlists still in Spotify, with their current name', () async {
      when(
        () => api.getMyPlaylists(),
      ).thenAnswer((_) async => [dto('p1', 'Renamed'), dto('other', 'Other')]);

      final found = ok(
        await repo.findInLibrary([
          (id: 'p1', name: 'Old name'),
          (id: 'deleted', name: 'Gone'),
        ]),
      );

      expect(found, [(id: 'p1', name: 'Renamed')]);
    });

    test('no playlists: no Spotify call', () async {
      expect(ok(await repo.findInLibrary(const [])), isEmpty);
      verifyNever(() => api.getMyPlaylists());
    });

    test('Spotify errors are returned', () async {
      when(() => api.getMyPlaylists())
          .thenThrow(const SpotifyApiException(503, 'down'));
      expect(
        await repo.findInLibrary([(id: 'p1', name: 'A')]),
        isA<Error<dynamic>>(),
      );
    });
  });

  test('addPermanentPlaylists adds new ones and keeps known ones', () async {
    await save('p1', 'Mine', AppPlaylistKind.permanent, 1);
    await save('pb', 'Playback', AppPlaylistKind.playback, 1);

    final added = ok(
      await repo.addPermanentPlaylists([
        (id: 'p1', name: 'From file'),
        (id: 'pb', name: 'From file'),
        (id: 'p2', name: 'New'),
        (id: 'p2', name: 'New again'),
      ]),
    );

    expect(added, 1);
    final rows = await db.select(db.appPlaylists).get();
    expect(
      {for (final r in rows) r.id: (r.name, r.kind)},
      {
        'p1': ('Mine', AppPlaylistKind.permanent),
        'pb': ('Playback', AppPlaylistKind.playback),
        'p2': ('New', AppPlaylistKind.permanent),
      },
    );
  });
}
