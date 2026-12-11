import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/discover_parameter_repository.dart';
import 'package:playtier/data/services/music_data/music_data_source.dart';
import 'package:playtier/domain/models/discover_parameter.dart';
import 'package:playtier/domain/models/result.dart';

class MockMusicData extends Mock implements MusicDataSource {}

void main() {
  late MockMusicData musicData;
  late DateTime now;
  late DiscoverParameterRepository repo;

  setUp(() {
    musicData = MockMusicData();
    now = DateTime(2026, 12, 1, 23);
    repo = DiscoverParameterRepository(musicData: musicData, clock: () => now);
    when(() => musicData.searchArtists(any(), limit: any(named: 'limit')))
        .thenAnswer((_) async => ['Mon Laferte']);
    when(() => musicData.getChartTopTags(limit: any(named: 'limit')))
        .thenAnswer((_) async => ['rock', 'Cumbia', 'Synthpop', 'pop rock']);
  });

  List<DiscoverParameter> ok(Result<List<DiscoverParameter>> result) =>
      (result as Ok<List<DiscoverParameter>>).value;

  test('artists first, then genres (starting with the query first)', () async {
    final result = ok(await repo.search('  Ro '));

    expect(result.first.isArtist, isTrue);
    expect(result.first.label, 'Mon Laferte');
    expect(result.first.id, 'external:mon laferte');
    expect(
      [
        for (final p in result)
          if (!p.isArtist) p.id,
      ],
      ['rock', 'pop rock'],
    );
    verify(() => musicData.searchArtists('ro', limit: any(named: 'limit')))
        .called(1);
  });

  test('genre names are lower-case', () async {
    final result = ok(await repo.search('cum'));
    expect(
      [
        for (final p in result)
          if (!p.isArtist) p.id,
      ],
      ['cumbia'],
    );
  });

  test('the same query is read from the cache for 10 minutes', () async {
    await repo.search('mon');
    await repo.search('MON');
    now = now.add(const Duration(minutes: 9));
    await repo.search('mon');
    verify(() => musicData.searchArtists('mon', limit: any(named: 'limit')))
        .called(1);

    now = now.add(const Duration(minutes: 2));
    await repo.search('mon');
    verify(() => musicData.searchArtists('mon', limit: any(named: 'limit')))
        .called(1);
  });

  test('only the last 20 queries are kept', () async {
    for (var i = 0; i < 21; i++) {
      await repo.search('q$i');
    }
    await repo.search('q0'); // Dropped: asked again.
    await repo.search('q20'); // Still cached.

    verify(() => musicData.searchArtists('q0', limit: any(named: 'limit')))
        .called(2);
    verify(() => musicData.searchArtists('q20', limit: any(named: 'limit')))
        .called(1);
  });

  test('the top tags are read once', () async {
    await repo.search('a');
    await repo.search('b');
    verify(() => musicData.getChartTopTags(limit: any(named: 'limit')))
        .called(1);
  });

  test('failed tags: artists are still returned; tags tried again', () async {
    when(() => musicData.getChartTopTags(limit: any(named: 'limit')))
        .thenThrow(Exception('offline'));
    final first = ok(await repo.search('rock'));
    expect([for (final p in first) p.label], ['Mon Laferte']);

    when(() => musicData.getChartTopTags(limit: any(named: 'limit')))
        .thenAnswer((_) async => ['rock']);
    expect(ok(await repo.search('rock')).last.id, 'rock');
  });

  test('failed artists: genres are still returned', () async {
    when(() => musicData.searchArtists(any(), limit: any(named: 'limit')))
        .thenThrow(Exception('offline'));
    final result = ok(await repo.search('rock'));
    expect([for (final p in result) p.id], ['rock', 'pop rock']);
  });

  test('both failed: Result.error', () async {
    when(() => musicData.searchArtists(any(), limit: any(named: 'limit')))
        .thenThrow(Exception('offline'));
    when(() => musicData.getChartTopTags(limit: any(named: 'limit')))
        .thenThrow(Exception('offline'));
    expect(await repo.search('mon'), isA<Error<List<DiscoverParameter>>>());
  });

  test(
    'without a music data source or an empty query: nothing, no requests',
    () async {
      final none = DiscoverParameterRepository(musicData: null);
      expect(none.isAvailable, isFalse);
      expect(ok(await none.search('rock')), isEmpty);
      expect(ok(await repo.search('   ')), isEmpty);
      verifyNever(
        () => musicData.searchArtists(any(), limit: any(named: 'limit')),
      );
    },
  );
}
