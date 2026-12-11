import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/playback_cover_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/local/file_service.dart';
import 'package:playtier/data/services/local/file_service_exception.dart';
import 'package:playtier/data/services/spotify/spotify_api_exception.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/models/result.dart';

class MockApi extends Mock implements SpotifyApiService {}

class MockFiles extends Mock implements FileService {}

class MockPlaylists extends Mock implements PlaylistRepository {}

/// Base64 of the fake encoder: the default asset is [1, 2, 3] → "AQID",
/// an imported image [9, 9, 9] → "CQkJ".
Future<String> fakeEncode(Uint8List bytes) async {
  if (bytes.first == 0) throw const FormatException('not an image');
  return switch (bytes.first) {
    1 => 'AQID',
    _ => 'CQkJ',
  };
}

void main() {
  late AppDatabase db;
  late SettingsRepository settings;
  late MockApi api;
  late MockFiles files;
  late MockPlaylists playlists;
  late int defaultLoads;

  PlaybackCoverRepository create() => PlaybackCoverRepository(
    api: api,
    settings: settings,
    files: files,
    playlists: playlists,
    loadDefault: () async {
      defaultLoads++;
      return Uint8List.fromList([1, 2, 3]);
    },
    encode: fakeEncode,
  );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
    api = MockApi();
    files = MockFiles();
    playlists = MockPlaylists();
    defaultLoads = 0;
    when(() => api.uploadPlaylistCover(any(), any())).thenAnswer((_) async {});
    when(playlists.ensurePlaybackPlaylist)
        .thenAnswer((_) async => const Result.ok('pb'));
  });
  tearDown(() => db.close());

  group('ensureUploaded', () {
    test('uploads the default cover once', () async {
      final repo = create();

      await repo.ensureUploaded('pb');
      await repo.ensureUploaded('pb');

      verify(() => api.uploadPlaylistCover('pb', 'AQID')).called(1);
      expect(await settings.getPlaybackCoverUploaded(), startsWith('pb:'));
    });

    test('after a restart the same cover is not uploaded again', () async {
      await create().ensureUploaded('pb');
      await create().ensureUploaded('pb');

      verify(() => api.uploadPlaylistCover(any(), any())).called(1);
    });

    test('a new playback playlist gets the cover again', () async {
      await create().ensureUploaded('pb');
      await create().ensureUploaded('pb2');

      verify(() => api.uploadPlaylistCover('pb2', 'AQID')).called(1);
    });

    test('uses the imported cover when there is one', () async {
      await settings.setPlaybackCover('CQkJ');

      await create().ensureUploaded('pb');

      verify(() => api.uploadPlaylistCover('pb', 'CQkJ')).called(1);
      expect(defaultLoads, 0);
    });

    test(
      'a failed upload is not retried in the same run, only later',
      () async {
        when(() => api.uploadPlaylistCover(any(), any()))
            .thenThrow(const SpotifyApiException(500, 'error'));
        final repo = create();

        await repo.ensureUploaded('pb');
        await repo.ensureUploaded('pb');
        verify(() => api.uploadPlaylistCover(any(), any())).called(1);
        expect(await settings.getPlaybackCoverUploaded(), isNull);

        when(() => api.uploadPlaylistCover(any(), any()))
            .thenAnswer((_) async {});
        await create().ensureUploaded('pb');
        verify(() => api.uploadPlaylistCover('pb', 'AQID')).called(1);
      },
    );
  });

  group('importCover', () {
    test('cancelled dialog: Ok(false), nothing saved', () async {
      when(() => files.pickImage(title: any(named: 'title')))
          .thenAnswer((_) async => null);

      expect(await create().importCover(), isA<Ok<bool>>());
      expect(await settings.getPlaybackCover(), isNull);
      verifyNever(() => api.uploadPlaylistCover(any(), any()));
    });

    test('saves the image and uploads it to the playback playlist', () async {
      when(() => files.pickImage(title: any(named: 'title'))).thenAnswer(
        (_) async => (name: 'me.png', bytes: Uint8List.fromList([9, 9, 9])),
      );
      final repo = create();
      await repo.ensureUploaded('pb'); // Default already there.

      final result = await repo.importCover();

      expect(result, isA<Ok<bool>>().having((r) => r.value, 'value', true));
      expect(await settings.getPlaybackCover(), 'CQkJ');
      expect(await repo.hasCustomCover(), isTrue);
      verify(() => api.uploadPlaylistCover('pb', 'CQkJ')).called(1);
    });

    test('an invalid image is not saved', () async {
      when(() => files.pickImage(title: any(named: 'title'))).thenAnswer(
        (_) async => (name: 'x.png', bytes: Uint8List.fromList([0, 1])),
      );

      final result = await create().importCover();

      expect(
        result,
        isA<Error<bool>>().having(
          (e) => (e.error as CoverException).kind,
          'kind',
          CoverErrorKind.invalidImage,
        ),
      );
      expect(await settings.getPlaybackCover(), isNull);
    });

    test('without the new scope: saved, missingPermission', () async {
      when(() => files.pickImage(title: any(named: 'title'))).thenAnswer(
        (_) async => (name: 'me.jpg', bytes: Uint8List.fromList([9])),
      );
      when(() => api.uploadPlaylistCover(any(), any()))
          .thenThrow(const SpotifyApiException(401, 'Insufficient scope'));

      final result = await create().importCover();

      expect(
        (result as Error<bool>).error,
        isA<CoverException>().having(
          (e) => e.kind,
          'kind',
          CoverErrorKind.missingPermission,
        ),
      );
      expect(await settings.getPlaybackCover(), 'CQkJ');
    });

    test('file errors are returned as they are', () async {
      when(() => files.pickImage(title: any(named: 'title'))).thenThrow(
        const FileServiceException(FileErrorKind.tooLarge, 'Too large.'),
      );

      final result = await create().importCover();

      expect((result as Error<bool>).error, isA<FileServiceException>());
    });
  });

  test(
    'useDefault removes the imported cover and uploads the default',
    () async {
      await settings.setPlaybackCover('CQkJ');
      final repo = create();

      expect(await repo.useDefault(), isA<Ok<void>>());

      expect(await settings.getPlaybackCover(), isNull);
      expect(await repo.hasCustomCover(), isFalse);
      verify(() => api.uploadPlaylistCover('pb', 'AQID')).called(1);
    },
  );

  test('currentCoverBytes decodes the current cover', () async {
    expect(await create().currentCoverBytes(), [1, 2, 3]);
  });
}
