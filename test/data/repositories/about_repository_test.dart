import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/about_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/local/tables.dart';
import 'package:playtier/data/services/music_data/music_data_source.dart';
import 'package:playtier/domain/models/playback_state.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/track_about.dart';

class MockMusicData extends Mock implements MusicDataSource {}

PlaybackState playing(String trackId) => PlaybackState(
  trackUri: 'spotify:track:$trackId',
  trackName: 'Uprising',
  artistNames: const ['Muse', 'Guest'],
  albumName: 'The Resistance',
  duration: const Duration(minutes: 5),
  position: Duration.zero,
  isPlaying: true,
  updatedAt: DateTime(2026, 1, 1),
);

TrackAbout ok(Result<TrackAbout> result) => switch (result) {
  Ok(:final value) => value,
  Error(:final error) => throw error,
};

void main() {
  late AppDatabase db;
  late MockMusicData musicData;
  late AboutRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    musicData = MockMusicData();
    repo = AboutRepository(db: db, musicData: musicData);

    when(() => musicData.getTrackInfo(any(), any())).thenAnswer(
      (_) async => (
        summary: 'A song.',
        tags: ['Alternative Rock', 'seen live'],
        url: 'https://en.wikipedia.org/t',
      ),
    );
    when(() => musicData.getArtistInfo(any())).thenAnswer(
      (_) async =>
          (bio: 'A band.', tags: ['rock'], url: 'https://en.wikipedia.org/a'),
    );
  });
  tearDown(() => db.close());

  /// Track t1 by artists a1 (position 0) and a2 (position 1).
  Future<void> insertLibraryTrack() async {
    await db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            id: 't1',
            uri: 'spotify:track:t1',
            name: 'Uprising',
            albumId: 'al1',
            albumName: 'The Resistance',
            durationMs: 300000,
            releaseDate: const Value('2009-09-14'),
            position: 0,
          ),
        );
    for (final (i, id) in ['a1', 'a2'].indexed) {
      await db
          .into(db.artists)
          .insert(ArtistsCompanion.insert(id: id, name: id));
      await db
          .into(db.trackArtists)
          .insert(
            TrackArtistsCompanion.insert(
              trackId: 't1',
              artistId: id,
              position: i,
            ),
          );
    }
    await db
        .into(db.artistGenres)
        .insert(
          ArtistGenresCompanion.insert(
            artistId: 'a1',
            genre: 'alternative rock',
            source: GenreSource.spotify,
          ),
        );
    await db
        .into(db.artistGenres)
        .insert(
          ArtistGenresCompanion.insert(
            artistId: 'a2',
            genre: 'pop',
            source: GenreSource.musicBrainz,
          ),
        );
  }

  test('library track: music data texts + library genres and date', () async {
    await insertLibraryTrack();

    final about = ok(await repo.get(playing('t1')));
    expect(about.trackDescription, 'A song.');
    expect(about.artistName, 'Muse');
    expect(about.artistBio, 'A band.');
    expect(about.genres, ['alternative rock', 'pop']);
    expect(about.releaseDate, '2009-09-14');
    expect(about.moreInfoUrl, 'https://en.wikipedia.org/t');
    verify(() => musicData.getTrackInfo('Muse', 'Uprising')).called(1);
    verify(() => musicData.getArtistInfo('Muse')).called(1);
  });

  test('track outside the library: genres from cleaned source tags', () async {
    final about = ok(await repo.get(playing('other')));
    expect(about.genres, ['alternative rock', 'rock']);
    expect(about.releaseDate, isNull);
  });

  test('second call uses the cache (misses too)', () async {
    when(() => musicData.getTrackInfo(any(), any()))
        .thenAnswer((_) async => null);
    when(() => musicData.getArtistInfo(any())).thenAnswer((_) async => null);

    final first = ok(await repo.get(playing('t9')));
    await repo.get(playing('t9'));

    expect(first.hasDescription, isFalse);
    verify(() => musicData.getTrackInfo(any(), any())).called(1);
    verify(() => musicData.getArtistInfo(any())).called(1);
  });

  test('music data error: returns local data and is not cached', () async {
    await insertLibraryTrack();
    when(() => musicData.getArtistInfo(any())).thenThrow(Exception('down'));

    final about = ok(await repo.get(playing('t1')));
    expect(about.trackDescription, 'A song.');
    expect(about.artistBio, isNull);
    expect(about.releaseDate, '2009-09-14');

    await repo.get(playing('t1'));
    verify(() => musicData.getArtistInfo(any())).called(2);
  });

  test('no music data source: only local data', () async {
    await insertLibraryTrack();
    final local = AboutRepository(db: db);

    final about = ok(await local.get(playing('t1')));
    expect(about.hasDescription, isFalse);
    expect(about.genres, ['alternative rock', 'pop']);
    expect(about.releaseDate, '2009-09-14');
  });
}
