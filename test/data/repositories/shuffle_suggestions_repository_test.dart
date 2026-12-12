import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/discover_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/repositories/shuffle_suggestions_repository.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/search_result.dart';
import 'package:playtier/domain/models/track.dart';

class MockDiscover extends Mock implements DiscoverRepository {}

class MockSettings extends Mock implements SettingsRepository {}

Track t(String id) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
  artistIds: const ['x'],
  albumId: 'al',
  albumName: 'Album',
  duration: const Duration(minutes: 3),
);

SearchResult s(String id) =>
    SearchResult(track: t(id), artistNames: const ['Someone'], inMain: false);

/// Suggestions like the list on screen, with a search cooldown (FR-19.2).
void main() {
  late MockDiscover discover;
  late MockSettings settings;
  late DateTime now;
  late ShuffleSuggestionsRepository repo;

  final rock = [t('r1'), t('r2')];
  final jazz = [t('j1')];

  setUpAll(() => registerFallbackValue(<Track>[]));

  setUp(() {
    discover = MockDiscover();
    settings = MockSettings();
    now = DateTime(2026, 12, 11, 22);
    when(() => discover.isAvailable).thenReturn(true);
    when(() => discover.similarTo(any()))
        .thenAnswer((_) async => Result.ok([s('s0'), s('s1'), s('s2')]));
    when(settings.getDismissedSuggestions).thenAnswer((_) async => {'s0'});
    when(() => settings.addDismissedSuggestion(any())).thenAnswer((_) async {});
    repo = ShuffleSuggestionsRepository(
      discover: discover,
      settings: settings,
      clock: () => now,
    );
  });

  test('one search seeded with the list, without "Not interested"', () async {
    final load = await repo.load(rock);

    expect(load.suggestions.map((r) => r.track.id), ['s1', 's2']);
    expect(load.wait, isNull);
    verify(() => discover.similarTo(rock)).called(1);
  });

  test('the same list again reuses its suggestions: no search', () async {
    await repo.load(rock);
    now = now.add(const Duration(minutes: 5));

    final again = await repo.load([rock[1], rock[0]]);

    expect(again.suggestions, isNotEmpty);
    verify(() => discover.similarTo(any())).called(1);
  });

  test('another list within 60 s waits; after it, it searches', () async {
    await repo.load(rock);
    now = now.add(const Duration(seconds: 20));

    final early = await repo.load(jazz);
    expect(early.suggestions, isEmpty);
    expect(early.wait, const Duration(seconds: 40));

    now = now.add(const Duration(seconds: 41));
    final later = await repo.load(jazz);
    expect(later.suggestions, isNotEmpty);
    verify(() => discover.similarTo(any())).called(2);
  });

  test('a failed search says so and still starts the cooldown', () async {
    when(() => discover.similarTo(any()))
        .thenAnswer((_) async => Result.error(Exception('offline')));

    final load = await repo.load(rock);

    expect(load.suggestions, isEmpty);
    expect(load.error, isA<Exception>());
    expect((await repo.load(jazz)).wait, isNotNull);
  });

  test('"Not interested" is saved', () async {
    await repo.dismiss('s5');
    verify(() => settings.addDismissedSuggestion('s5')).called(1);
  });
}
