import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/services/listenbrainz/listenbrainz_service.dart';
import 'package:playtier/data/services/music_data/open_music_service.dart';
import 'package:playtier/data/services/musicbrainz/musicbrainz_api_exception.dart';
import 'package:playtier/data/services/musicbrainz/musicbrainz_service.dart';
import 'package:playtier/data/services/wikipedia/wikipedia_service.dart';

class MockMusicBrainz extends Mock implements MusicBrainzService {}

class MockListenBrainz extends Mock implements ListenBrainzService {}

class MockWikipedia extends Mock implements WikipediaService {}

LbRadioRecording radio(String recording, String artistMbid, String name) =>
    (recordingMbid: recording, artistMbid: artistMbid, artistName: name);

void main() {
  late MockMusicBrainz mb;
  late MockListenBrainz lb;
  late MockWikipedia wiki;
  late OpenMusicService service;

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    mb = MockMusicBrainz();
    lb = MockListenBrainz();
    wiki = MockWikipedia();
    service = OpenMusicService(
      musicBrainz: mb,
      listenBrainz: lb,
      wikipedia: wiki,
    );
    when(() => mb.searchArtist(any())).thenAnswer((_) async => 'muse-id');
    when(() => wiki.findArtistSummary(any())).thenAnswer((_) async => null);
    when(() => lb.getRecordingNames(any())).thenAnswer(
      (inv) async => [
        for (final id in inv.positionalArguments.first as List<String>)
          (mbid: id, name: 'Song $id', artist: 'Artist $id'),
      ],
    );
  });

  test('top tracks: artist id once (cached), then ListenBrainz', () async {
    when(() => lb.getTopRecordingsForArtist('muse-id')).thenAnswer(
      (_) async => [
        for (var i = 0; i < 5; i++)
          (mbid: 'r$i', name: 'Song $i', artist: 'Muse'),
      ],
    );

    final first = await service.getArtistTopTracks('Muse', limit: 3);
    await service.getArtistTopTracks('MUSE ');

    expect([for (final t in first) t.name], ['Song 0', 'Song 1', 'Song 2']);
    verify(() => mb.searchArtist(any())).called(1);
  });

  test('an unknown artist gives empty lists, no ListenBrainz call', () async {
    when(() => mb.searchArtist(any())).thenAnswer((_) async => null);

    expect(await service.getArtistTopTracks('Nobody'), isEmpty);
    expect(await service.getSimilarArtists('Nobody'), isEmpty);
    expect(await service.getArtistInfo('Nobody'), isNull);
    verifyNever(() => lb.getTopRecordingsForArtist(any()));
  });

  test('a MusicBrainz error is not cached', () async {
    when(() => mb.searchArtist(any()))
        .thenThrow(const MusicBrainzApiException(503, 'busy'));
    await expectLater(
      service.getArtistTopTracks('Muse'),
      throwsA(isA<MusicBrainzApiException>()),
    );

    when(() => mb.searchArtist(any())).thenAnswer((_) async => 'muse-id');
    when(() => lb.getTopRecordingsForArtist(any()))
        .thenAnswer((_) async => const []);
    expect(await service.getArtistTopTracks('Muse'), isEmpty);
    verify(() => lb.getTopRecordingsForArtist('muse-id')).called(1);
  });

  test('tag tracks: lower-case tag, names from the metadata', () async {
    when(() => lb.getTagRecordings(any(), count: any(named: 'count')))
        .thenAnswer((_) async => ['a', 'b', 'c']);

    final tracks = await service.getTagTopTracks(' Rock ', limit: 2);

    expect([for (final t in tracks) t.name], ['Song a', 'Song b']);
    verify(() => lb.getTagRecordings('rock', count: 2)).called(1);
  });

  test('similar artists leave out the seed, best first', () async {
    when(
      () => lb.getArtistRadio(
        any(),
        maxSimilarArtists: any(named: 'maxSimilarArtists'),
        recordingsPerArtist: any(named: 'recordingsPerArtist'),
      ),
    ).thenAnswer(
      (_) async => {
        'muse-id': [radio('r0', 'muse-id', 'Muse')],
        'p': [radio('r1', 'p', 'Placebo')],
        'k': [radio('r2', 'k', 'Keane')],
      },
    );

    final result = await service.getSimilarArtists('Muse', limit: 10);

    expect([for (final a in result) a.name], ['Placebo', 'Keane']);
    expect(result.first.match, greaterThan(result.last.match));
  });

  test('similar tracks: one per similar artist, then the next ones', () async {
    when(
      () => lb.getArtistRadio(
        any(),
        maxSimilarArtists: any(named: 'maxSimilarArtists'),
        recordingsPerArtist: any(named: 'recordingsPerArtist'),
      ),
    ).thenAnswer(
      (_) async => {
        'muse-id': [radio('seed', 'muse-id', 'Muse')],
        'p': [radio('p1', 'p', 'Placebo'), radio('p2', 'p', 'Placebo')],
        'k': [radio('k1', 'k', 'Keane'), radio('k2', 'k', 'Keane')],
      },
    );

    final result = await service.getSimilarTracks('Muse', 'Uprising', limit: 3);

    expect([for (final t in result) t.name], ['Song p1', 'Song k1', 'Song p2']);
  });

  test(
    'chart tags: common genres first, then MusicBrainz, no repeats',
    () async {
      when(mb.getAllGenreNames).thenAnswer((_) async => ['acid jazz', 'Rock']);

      final tags = await service.getChartTopTags(limit: 5000);

      expect(tags.first, OpenMusicService.popularGenres.first);
      expect(tags.where((t) => t.toLowerCase() == 'rock'), hasLength(1));
      expect(tags.last, 'acid jazz');
      await service.getChartTopTags();
      verify(mb.getAllGenreNames).called(1);
    },
  );

  test('chart tags without MusicBrainz: only the common genres', () async {
    when(mb.getAllGenreNames)
        .thenThrow(const MusicBrainzApiException(503, 'busy'));

    final tags = await service.getChartTopTags(limit: 5000);

    expect(tags, OpenMusicService.popularGenres);
  });

  test('searchArtists remembers ids: no second search later', () async {
    when(() => mb.searchArtists(any(), limit: any(named: 'limit'))).thenAnswer(
      (_) async => [
        (id: 'bb-id', name: 'Bad Bunny', score: 100),
        (id: 'bb-2', name: 'bad bunny', score: 50),
      ],
    );
    when(() => lb.getTopRecordingsForArtist('bb-id'))
        .thenAnswer((_) async => const []);

    expect(await service.searchArtists('bad bun'), ['Bad Bunny']);
    await service.getArtistTopTracks('Bad Bunny');

    verifyNever(() => mb.searchArtist(any()));
    verify(() => lb.getTopRecordingsForArtist('bb-id')).called(1);
  });

  test('artist info: Wikipedia biography and MusicBrainz genres', () async {
    when(() => mb.getArtistAbout('muse-id')).thenAnswer(
      (_) async => (
        genres: [(name: 'alternative rock', count: 9)],
        wikidataUrl: 'https://www.wikidata.org/wiki/Q22151',
      ),
    );
    when(() => wiki.summaryForWikidata(any())).thenAnswer(
      (_) async => (extract: 'An English band.', url: 'https://en.wiki/Muse'),
    );

    final info = await service.getArtistInfo('Muse');

    expect(info?.bio, 'An English band.');
    expect(info?.tags, ['alternative rock']);
    expect(info?.url, 'https://en.wiki/Muse');
  });

  test('artist info without Wikidata links to MusicBrainz', () async {
    when(() => mb.getArtistAbout('muse-id')).thenAnswer(
      (_) async => (genres: const <MusicBrainzGenre>[], wikidataUrl: null),
    );

    final info = await service.getArtistInfo('Muse');

    expect(info?.bio, isNull);
    expect(info?.url, 'https://musicbrainz.org/artist/muse-id');
    verifyNever(() => wiki.summaryForWikidata(any()));
  });

  test('without a Wikidata link: Wikipedia article by title', () async {
    when(() => mb.getArtistAbout('muse-id')).thenAnswer(
      (_) async => (genres: const <MusicBrainzGenre>[], wikidataUrl: null),
    );
    when(() => wiki.findArtistSummary('Nasa Histoires')).thenAnswer(
      (_) async => (
        extract: 'Nasa Histoires es una banda colombiana.',
        url: 'https://es.wikipedia.org/wiki/Nasa_Histoires',
      ),
    );

    final info = await service.getArtistInfo('Nasa Histoires');

    expect(info?.bio, 'Nasa Histoires es una banda colombiana.');
    expect(info?.url, 'https://es.wikipedia.org/wiki/Nasa_Histoires');
  });

  test('an artist unknown to MusicBrainz can still have a biography', () async {
    when(() => mb.searchArtist(any())).thenAnswer((_) async => null);
    when(() => wiki.findArtistSummary(any())).thenAnswer(
      (_) async => (extract: 'A band.', url: 'https://es.wikipedia.org/x'),
    );

    final info = await service.getArtistInfo('Someone');

    expect(info?.bio, 'A band.');
    expect(info?.tags, isEmpty);
  });

  test('track info: tags and the MusicBrainz page, no summary', () async {
    when(() => mb.searchRecording('Muse', 'Uprising'))
        .thenAnswer((_) async => (id: 'r1', tags: ['rock']));

    final info = await service.getTrackInfo('Muse', 'Uprising');

    expect(info?.summary, isNull);
    expect(info?.tags, ['rock']);
    expect(info?.url, 'https://musicbrainz.org/recording/r1');
  });

  test('similar tags are not available for free', () async {
    expect(await service.getSimilarTags('rock'), isEmpty);
  });
}
