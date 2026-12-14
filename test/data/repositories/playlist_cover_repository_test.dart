import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/playback_cover_repository.dart';
import 'package:playtier/data/repositories/playlist_cover_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/local/file_service.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_dto.dart';
import 'package:playtier/data/services/spotify/spotify_api_exception.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/models/result.dart';

class MockApi extends Mock implements SpotifyApiService {}

class MockFiles extends Mock implements FileService {}

/// [0, …] is not an image; anything else encodes to "CQkJ".
Future<String> fakeEncode(Uint8List bytes) async {
  if (bytes.first == 0) throw const FormatException('not an image');
  return 'CQkJ';
}

SpotifyPlaylistDto info(String? imageUrl) => SpotifyPlaylistDto(
  id: 'p1',
  name: 'Mine',
  ownerId: 'me',
  trackCount: 3,
  imageUrl: imageUrl,
);

/// Changing a playlist's cover with an image from the device.
void main() {
  late AppDatabase db;
  late SettingsRepository settings;
  late MockApi api;
  late MockFiles files;
  late PlaylistCoverRepository repo;
  late List<Duration> waits;

  void pick(List<int>? bytes) =>
      when(() => files.pickImage(title: any(named: 'title'))).thenAnswer(
        (_) async => bytes == null
            ? null
            : (name: 'cover.jpg', bytes: Uint8List.fromList(bytes)),
      );

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
    api = MockApi();
    files = MockFiles();
    waits = [];
    when(() => api.uploadPlaylistCover(any(), any())).thenAnswer((_) async {});
    repo = PlaylistCoverRepository(
      api: api,
      files: files,
      settings: settings,
      encode: fakeEncode,
      wait: (delay) async => waits.add(delay),
    );
  });
  tearDown(() async {
    await repo.dispose();
    await db.close();
  });

  test('cancelled: nothing is uploaded', () async {
    pick(null);

    final result = await repo.changeCover('p1');

    expect((result as Ok).value, isNull);
    verifyNever(() => api.uploadPlaylistCover(any(), any()));
  });

  test('uploads the image and waits for the new URL', () async {
    pick([9, 9, 9]);
    final answers = [info('old'), info('new')];
    when(() => api.getPlaylistInfo('p1'))
        .thenAnswer((_) async => answers.removeAt(0));
    final changes = <CoverChange>[];
    repo.changes.listen(changes.add);

    final result = await repo.changeCover('p1', currentCoverUrl: 'old');

    verify(() => api.uploadPlaylistCover('p1', 'CQkJ')).called(1);
    final change = (result as Ok<CoverChange?>).value;
    expect(change?.coverUrl, 'new');
    expect(waits, hasLength(2), reason: 'stops when the URL changed');
    await pumpEventQueue();
    expect(changes.single.playlistId, 'p1');
  });

  test('the main playlist keeps its new cover for Home', () async {
    pick([9]);
    await settings.setMainPlaylistId('p1');
    await settings.setMainPlaylistInfo(name: 'Mine', coverUrl: 'old');
    when(() => api.getPlaylistInfo('p1')).thenAnswer((_) async => info('new'));

    await repo.changeCover('p1', currentCoverUrl: 'old');

    final main = await settings.getMainPlaylistInfo();
    expect(main.coverUrl, 'new');
    expect(main.name, 'Mine');
  });

  test('no new URL in time: still a success, without URL', () async {
    pick([9]);
    when(() => api.getPlaylistInfo('p1')).thenAnswer((_) async => info('old'));

    final result = await repo.changeCover('p1', currentCoverUrl: 'old');

    expect((result as Ok<CoverChange?>).value?.coverUrl, isNull);
    expect(waits, PlaylistCoverRepository.checks);
  });

  test('not an image', () async {
    pick([0]);

    final result = await repo.changeCover('p1');

    expect(
      (result as Error).error,
      isA<CoverException>().having(
        (e) => e.kind,
        'kind',
        CoverErrorKind.invalidImage,
      ),
    );
    verifyNever(() => api.uploadPlaylistCover(any(), any()));
  });

  test('403 asks to log in again (missing scope)', () async {
    pick([9]);
    when(() => api.uploadPlaylistCover(any(), any()))
        .thenThrow(const SpotifyApiException(403, 'forbidden'));

    final result = await repo.changeCover('p1');

    expect(
      ((result as Error).error as CoverException).kind,
      CoverErrorKind.missingPermission,
    );
  });

  group('the Liked page (only on this device)', () {
    test('none by default', () async {
      expect(await repo.likedCover(), isNull);
    });

    test('a picked image is saved, not uploaded, and announced', () async {
      pick([9]);
      final changes = <CoverChange>[];
      repo.changes.listen(changes.add);

      final result = await repo.changeLikedCover();

      expect((result as Ok<Uint8List?>).value, isNotNull);
      expect(await repo.likedCover(), isNotNull);
      verifyNever(() => api.uploadPlaylistCover(any(), any()));
      await pumpEventQueue();
      expect(changes.single.playlistId, PlaylistCoverRepository.likedPageId);
    });

    test('remove goes back to the default', () async {
      pick([9]);
      await repo.changeLikedCover();

      await repo.removeLikedCover();

      expect(await repo.likedCover(), isNull);
    });

    test('not an image is refused', () async {
      pick([0]);

      final result = await repo.changeLikedCover();

      expect(
        ((result as Error).error as CoverException).kind,
        CoverErrorKind.invalidImage,
      );
    });
  });
}
