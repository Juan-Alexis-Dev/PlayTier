import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/spotify/dto/spotify_artist_dto.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_dto.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_item_dto.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/track.dart';

class MockApi extends Mock implements SpotifyApiService {}

class MockSettings extends Mock implements SettingsRepository {}

const uri = 'spotify:track:t1';

SpotifyPlaylistDto info(String snapshot) => SpotifyPlaylistDto(
  id: 'main1',
  name: 'Main',
  ownerId: 'me',
  trackCount: 1,
  snapshotId: snapshot,
);

const item = SpotifyPlaylistItemDto(
  id: 't1',
  uri: uri,
  name: 'Song',
  durationMs: 1000,
  albumId: 'al',
  albumName: 'Album',
  artists: [SpotifyArtistDto(id: 'a1', name: 'Muse')],
);

/// Adding a track to the main playlist (FR-2.6, FR-2.7): it is inserted
/// locally with the data already known, without re-downloading the whole
/// playlist; repeated or parallel adds do nothing; if the track data cannot
/// be read, a sync brings it in (fallback).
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
    when(
      () => settings.setMainPlaylistInfo(
        name: any(named: 'name'),
        coverUrl: any(named: 'coverUrl'),
      ),
    ).thenAnswer((_) async {});
    // The POST answers with the new snapshot.
    when(() => api.addPlaylistItems(any(), any()))
        .thenAnswer((_) async => 's2');
    when(() => api.getTrack(any())).thenAnswer((_) async => item);
    // Stale snapshot for the fallback: the sync sees no change.
    await db
        .into(db.syncState)
        .insert(
          SyncStateCompanion.insert(
            playlistId: 'main1',
            snapshotId: 's1',
            lastSyncedAt: DateTime(2026),
          ),
        );
    when(() => api.getPlaylistInfo(any())).thenAnswer((_) async => info('s1'));
  });
  tearDown(() => db.close());

  Future<TrackRow?> localTrack() =>
      (db.select(db.tracks)..where((t) => t.uri.equals(uri))).getSingleOrNull();

  group('local insert', () {
    test('inserts the track with level 1 using 2 requests, no sync', () async {
      expect(await repo.addToMain(uri), isA<Ok<void>>());

      final track = await localTrack();
      expect(track?.name, 'Song');
      expect(track?.position, 0);
      expect(track?.addedAt, isNotNull);
      final level = await (db.select(
        db.trackLevels,
      )..where((l) => l.trackId.equals('t1'))).getSingle();
      expect(level.level, 1);
      final artist = await db.select(db.artists).getSingle();
      expect(artist.name, 'Muse');
      final link = await db.select(db.trackArtists).getSingle();
      expect((link.trackId, link.artistId), ('t1', 'a1'));

      // The new snapshot is stored, so the next sync does not re-download.
      final state = await db.select(db.syncState).getSingle();
      expect(state.snapshotId, 's2');

      verify(() => api.addPlaylistItems('main1', [uri])).called(1);
      verify(() => api.getTrack('t1')).called(1);
      verifyNever(() => api.getPlaylistInfo(any()));
      verifyNever(() => api.getPlaylistItems(any()));
      expect(repo.isPendingAdd(uri), isFalse);
    });

    test('with the track already known only the POST is sent', () async {
      const known = Track(
        id: 't1',
        uri: uri,
        name: 'Song',
        artistIds: ['a1', 'a2'],
        albumId: 'al',
        albumName: 'Album',
        duration: Duration(seconds: 1),
        coverUrl: 'https://img/t1',
      );

      await repo.addToMain(uri, track: known, artistNames: ['Muse', 'Guest']);

      expect((await localTrack())?.coverUrl, 'https://img/t1');
      final links = await db.select(db.trackArtists).get();
      expect(links.map((l) => (l.artistId, l.position)), [
        ('a1', 0),
        ('a2', 1),
      ]);
      verifyNever(() => api.getTrack(any()));
    });

    test('is appended after the last track', () async {
      await db
          .into(db.tracks)
          .insert(
            TracksCompanion.insert(
              id: 'old',
              uri: 'spotify:track:old',
              name: 'Old',
              albumId: 'al',
              albumName: 'Album',
              durationMs: 1000,
              position: 4,
            ),
          );

      await repo.addToMain(uri);

      expect((await localTrack())?.position, 5);
    });

    test('a second add does nothing: the track is already local', () async {
      await repo.addToMain(uri);
      expect(await repo.addToMain(uri), isA<Ok<void>>());

      verify(() => api.addPlaylistItems('main1', [uri])).called(1);
    });

    test('parallel taps share one request', () async {
      final gate = Completer<String?>();
      when(() => api.addPlaylistItems(any(), any()))
          .thenAnswer((_) => gate.future);

      final first = repo.addToMain(uri);
      final second = repo.addToMain(uri);
      gate.complete('s2');
      await Future.wait([first, second]);

      verify(() => api.addPlaylistItems('main1', [uri])).called(1);
    });

    test('a failed add is not pending, so it can be retried', () async {
      when(() => api.addPlaylistItems(any(), any()))
          .thenThrow(Exception('offline'));

      expect(await repo.addToMain(uri), isA<Error<void>>());
      expect(repo.isPendingAdd(uri), isFalse);
      expect(await localTrack(), isNull);

      when(() => api.addPlaylistItems(any(), any()))
          .thenAnswer((_) async => 's2');
      expect(await repo.addToMain(uri), isA<Ok<void>>());
      verify(() => api.addPlaylistItems('main1', [uri])).called(2);
    });
  });

  group('stale snapshot right after an own add', () {
    test(
      'Spotify still reporting the replaced snapshot is no change',
      () async {
        await repo.addToMain(uri); // stored s1 → s2 (from the POST)
        // GET still answers with s1 for a moment.
        when(() => api.getPlaylistInfo(any()))
            .thenAnswer((_) async => info('s1'));

        expect(await repo.syncIfChanged(), isA<Ok<bool>>());

        verifyNever(() => api.getPlaylistItems(any()));
        final state = await db.select(db.syncState).getSingle();
        expect(state.snapshotId, 's2'); // the newer snapshot is kept
      },
    );

    test('any other snapshot is a real change and syncs', () async {
      await repo.addToMain(uri);
      when(() => api.getPlaylistInfo(any()))
          .thenAnswer((_) async => info('s3')); // changed in Spotify
      when(() => api.getPlaylistItems(any())).thenAnswer((_) async => [item]);

      await repo.syncIfChanged();

      verify(() => api.getPlaylistItems('main1')).called(1);
    });

    test('after the window, the old snapshot syncs again', () async {
      var now = DateTime(2026, 11, 28, 23);
      final timed = LibraryRepository(
        api: api,
        db: db,
        settings: settings,
        addSyncRetries: const [],
        clock: () => now,
      );
      await timed.addToMain(uri);
      when(() => api.getPlaylistItems(any())).thenAnswer((_) async => [item]);

      now = now.add(
        LibraryRepository.staleSnapshotWindow + const Duration(seconds: 1),
      );
      await timed.syncIfChanged();

      verify(() => api.getPlaylistItems('main1')).called(1);
    });

    test('a manual sync always downloads', () async {
      await repo.addToMain(uri);
      when(() => api.getPlaylistItems(any())).thenAnswer((_) async => [item]);

      await repo.syncIfChanged(force: true);

      verify(() => api.getPlaylistItems('main1')).called(1);
    });
  });

  group('fallback when the track cannot be read', () {
    setUp(() {
      when(() => api.getTrack(any())).thenThrow(Exception('offline'));
    });

    test('syncs instead and waits for it (pending)', () async {
      expect(await repo.addToMain(uri), isA<Ok<void>>());

      verify(() => api.getPlaylistInfo('main1')).called(1);
      expect(repo.isPendingAdd(uri), isTrue);
      expect(await localTrack(), isNull);
    });

    test('an unplayable or relinked track also syncs', () async {
      when(() => api.getTrack(any())).thenAnswer((_) async => null);

      await repo.addToMain(uri);

      verify(() => api.getPlaylistInfo('main1')).called(1);
      expect(repo.isPendingAdd(uri), isTrue);
    });

    test(
      'a second add while waiting for the sync does not add again',
      () async {
        await repo.addToMain(uri);
        await repo.addToMain(uri);

        verify(() => api.addPlaylistItems('main1', [uri])).called(1);
      },
    );

    test('a sync that brings the track clears the pending add', () async {
      await repo.addToMain(uri);

      when(() => api.getPlaylistInfo(any()))
          .thenAnswer((_) async => info('s2'));
      when(() => api.getPlaylistItems(any())).thenAnswer((_) async => [item]);
      await repo.syncIfChanged();

      expect(repo.isPendingAdd(uri), isFalse);
    });

    test('a manual sync clears pending adds that never showed up', () async {
      await repo.addToMain(uri);
      when(() => api.getPlaylistItems(any())).thenAnswer((_) async => []);

      await repo.syncIfChanged(force: true);

      expect(repo.isPendingAdd(uri), isFalse);
    });

    test('retries the sync until the track shows up', () async {
      final retrying = LibraryRepository(
        api: api,
        db: db,
        settings: settings,
        addSyncRetries: const [Duration.zero, Duration.zero],
      );
      var checks = 0;
      when(() => api.getPlaylistInfo(any())).thenAnswer((_) async {
        checks++;
        // The first check right after the add is stale; the retry is not.
        return info(checks == 1 ? 's1' : 's2');
      });
      when(() => api.getPlaylistItems(any())).thenAnswer((_) async => [item]);

      await retrying.addToMain(uri);
      expect(retrying.isPendingAdd(uri), isTrue);

      // Let the retries (zero delays) and the database writes run.
      for (var i = 0; i < 50 && retrying.isPendingAdd(uri); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }

      expect(retrying.isPendingAdd(uri), isFalse);
      // Stops once the track is local: no second retry.
      expect(checks, 2);
    });
  });

  // Moved from the old library_repository_check.dart, which was never run.
  group('errors', () {
    test('fails without a main playlist', () async {
      when(settings.getMainPlaylistId).thenAnswer((_) async => null);

      expect(await repo.addToMain(uri), isA<Error<void>>());
      verifyNever(() => api.addPlaylistItems(any(), any()));
    });

    test('a Spotify error is returned and nothing is inserted', () async {
      when(() => api.addPlaylistItems(any(), any()))
          .thenThrow(Exception('403'));

      expect(await repo.addToMain(uri), isA<Error<void>>());
      expect(await localTrack(), isNull);
      expect(repo.isPendingAdd(uri), isFalse);
    });
  });
}
