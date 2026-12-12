import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/library_source.dart';
import 'package:playtier/data/repositories/liked_songs_access_exception.dart';
import 'package:playtier/data/services/spotify/spotify_api_exception.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/models/main_playlist.dart';

class MockApi extends Mock implements SpotifyApiService {}

void main() {
  late MockApi api;

  setUpAll(() => registerFallbackValue(<String>[]));
  setUp(() => api = MockApi());

  test('the saved id picks the source', () {
    expect(librarySourceFor('liked', api), isA<LikedSongsSource>());
    expect(
      librarySourceFor('37i9dQZF1DXcBWIGoYBM5M', api),
      isA<PlaylistSource>(),
    );
    expect(MainPlaylist.isLikedSongs('liked'), isTrue);
  });

  group('Liked Songs change detector (FR-16.3)', () {
    final newest = DateTime.utc(2026, 12, 10, 8);
    String v(int total, DateTime? date) =>
        LikedSongsSource.versionOf(total, date);

    test('same songs, same version', () {
      expect(v(812, newest), v(812, newest));
    });

    test('liking a song changes the count and the date', () {
      expect(
        v(813, newest.add(const Duration(minutes: 5))),
        isNot(v(812, newest)),
      );
    });

    test('unliking an old song changes the count', () {
      expect(v(811, newest), isNot(v(812, newest)));
    });

    test('unliking one and liking another changes the date', () {
      expect(
        v(812, newest.add(const Duration(days: 1))),
        isNot(v(812, newest)),
      );
    });

    test('the same moment in another time zone is the same version', () {
      expect(v(5, newest), v(5, newest.toLocal()));
    });

    test('info is one call', () async {
      when(() => api.getSavedTracksSummary())
          .thenAnswer((_) async => (total: 3, newestAddedAt: newest));

      final info = await LikedSongsSource(api).info();

      expect(info.version, v(3, newest));
      expect(info.coverUrl, isNull);
      verify(() => api.getSavedTracksSummary()).called(1);
      verifyNever(() => api.getSavedTracks());
    });
  });

  test('adding reads the new version, so no full download follows', () async {
    final newest = DateTime.utc(2026, 12, 11);
    when(() => api.saveToLibrary(any())).thenAnswer((_) async {});
    when(() => api.getSavedTracksSummary())
        .thenAnswer((_) async => (total: 4, newestAddedAt: newest));

    final version = await LikedSongsSource(api).add(['spotify:track:t1']);

    expect(version, LikedSongsSource.versionOf(4, newest));
    verify(() => api.saveToLibrary(['spotify:track:t1'])).called(1);
  });

  test('a session without the library scopes gets a clear error', () async {
    when(() => api.getSavedTracks())
        .thenThrow(const SpotifyApiException(403, 'Insufficient client scope'));

    expect(
      () => LikedSongsSource(api).items(),
      throwsA(isA<LikedSongsAccessException>()),
    );
  });

  test('a playlist keeps using its snapshot and playlist calls', () async {
    when(() => api.removePlaylistItems(any(), any()))
        .thenAnswer((_) async => 's9');
    final source = PlaylistSource(api, 'p1');

    expect(await source.remove(['spotify:track:t1']), 's9');
    expect(source.newestFirst, isFalse);
    verify(() => api.removePlaylistItems('p1', ['spotify:track:t1'])).called(1);
  });
}
