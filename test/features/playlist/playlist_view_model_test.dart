import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/playback_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/domain/models/filter_criteria.dart';
import 'package:playtier/domain/models/like_level.dart';
import 'package:playtier/domain/models/main_playlist.dart';
import 'package:playtier/domain/models/playback_exception.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/smart_rule.dart';
import 'package:playtier/domain/models/shuffle_mode.dart';
import 'package:playtier/domain/models/sort_option.dart';
import 'package:playtier/domain/models/track.dart';
import 'package:playtier/features/playlist/playlist_view_model.dart';

class MockLibrary extends Mock implements LibraryRepository {}

class MockLevels extends Mock implements LevelsRepository {}

class MockPlayback extends Mock implements PlaybackRepository {}

class MockPlaylists extends Mock implements PlaylistRepository {}

class MockSettings extends Mock implements SettingsRepository {}

Track track(String id, String artist) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
  artistIds: [artist],
  albumId: 'al1',
  albumName: 'Album',
  duration: const Duration(minutes: 3),
);

void main() {
  late MockLibrary library;
  late MockLevels levels;
  late MockPlayback playback;
  late MockPlaylists playlists;
  late MockSettings settings;

  setUpAll(() {
    registerFallbackValue(<String>[]);
    registerFallbackValue(<Track>[]);
    registerFallbackValue(track('fallback', 'a'));
    registerFallbackValue(LikeLevel.defaultLevel);
    registerFallbackValue(ShuffleMode.byLevels);
    registerFallbackValue(SortOption.defaultOption);
  });

  setUp(() {
    library = MockLibrary();
    levels = MockLevels();
    playback = MockPlayback();
    playlists = MockPlaylists();
    settings = MockSettings();
    when(settings.getShuffleMode).thenAnswer((_) async => ShuffleMode.byLevels);
    when(() => settings.setShuffleMode(any())).thenAnswer((_) async {});
    when(() => settings.getPlaylistSort(any())).thenAnswer((_) async => null);
    when(() => settings.setPlaylistSort(any(), any())).thenAnswer((_) async {});
    when(library.watchArtistGenres).thenAnswer((_) => Stream.value(const {}));
    when(levels.watchLevels).thenAnswer((_) => Stream.value(const {}));
    when(
      () => playback.playList(
        any(),
        startIndex: any(named: 'startIndex'),
        name: any(named: 'name'),
        tracks: any(named: 'tracks'),
      ),
    ).thenAnswer((_) async => const Result.ok(null));
    when(
      () => playback.playTracks(
        any(),
        startIndex: any(named: 'startIndex'),
        name: any(named: 'name'),
      ),
    ).thenAnswer((_) async => const Result.ok(null));
  });

  /// Ids of the tracks passed to `playTracks` with [startIndex] and
  /// [name].
  List<String> playedIds({required String name, int startIndex = 0}) {
    final captured =
        verify(
              () => playback.playTracks(
                captureAny(),
                startIndex: startIndex,
                name: name,
              ),
            ).captured.single
            as List<Track>;
    return [for (final t in captured) t.id];
  }

  PlaylistViewModel permanent() => PlaylistViewModel(
    playlistId: 'perm1',
    library: library,
    levels: levels,
    playback: playback,
    playlists: playlists,
    settings: settings,
  );

  group('permanent playlist', () {
    setUp(() {
      when(() => playlists.getPlaylistContent('perm1')).thenAnswer(
        (_) async => Result.ok((
          name: 'Road trip',
          coverUrl: 'https://img/1',
          tracks: [track('1', 'a'), track('2', 'b')],
          artistNames: const {'a': 'Muse', 'b': 'Blur'},
        )),
      );
    });

    test('loads name, cover and tracks from Spotify, not the cache', () async {
      final vm = permanent();
      await vm.init();

      expect(vm.isMain, isFalse);
      expect(vm.loaded, isTrue);
      expect(vm.name, 'Road trip');
      expect(vm.coverUrl, 'https://img/1');
      expect(vm.tracks.map((t) => t.id), ['1', '2']);
      expect(vm.artistsOf(vm.tracks.first), 'Muse');
      verifyNever(library.watchTracks);
      verifyNever(library.syncIfChanged);
    });

    test('Play without filters plays the playlist itself', () async {
      final vm = permanent();
      await vm.init();
      await vm.play();

      verify(
        () => playback.playList(
          'spotify:playlist:perm1',
          name: 'Road trip',
          tracks: any(named: 'tracks'),
        ),
      ).called(1);
      verifyNever(() => playlists.writePlaybackPlaylist(any()));
      verifyNever(settings.getMainPlaylistId);
    });

    test('Play with filters plays the visible list (temporary)', () async {
      final vm = permanent();
      await vm.init();
      vm.setFilters(FilterCriteria(artistIds: {'b'}));
      await vm.play();

      expect(playedIds(name: 'Road trip'), ['2']);
      verifyNever(
        () => playback.playList(
          any(),
          startIndex: any(named: 'startIndex'),
          name: any(named: 'name'),
          tracks: any(named: 'tracks'),
        ),
      );
    });

    test('Play follows the order on screen (current sort)', () async {
      final vm = permanent();
      await vm.init();
      final shown = [for (final t in vm.tracks) t.id];
      vm.setSort(const SortOption(SortField.title, SortDirection.descending));
      await vm.play();

      final ids = playedIds(name: 'Road trip');
      expect(ids, [for (final t in vm.tracks) t.id]);
      expect(ids, isNot(shown));
    });

    test('a new tap is not blocked while one is starting', () async {
      final first = Completer<Result<void>>();
      when(
        () => playback.playShuffled(
          any(),
          name: any(named: 'name'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) => first.future);

      final vm = permanent();
      await vm.init();
      unawaited(vm.shuffle());
      await Future<void>.delayed(Duration.zero);
      expect(vm.starting, isTrue);

      await vm.play();

      verify(
        () => playback.playList(
          'spotify:playlist:perm1',
          name: 'Road trip',
          tracks: any(named: 'tracks'),
        ),
      ).called(1);
      first.complete(const Result.ok(null));
      await Future<void>.delayed(Duration.zero);
      expect(vm.starting, isFalse);
    });

    test('tapping a track plays it with the following tracks', () async {
      when(() => playlists.getPlaylistContent('perm1')).thenAnswer(
        (_) async => Result.ok((
          name: 'Road trip',
          coverUrl: null,
          tracks: [track('1', 'a'), track('2', 'b'), track('3', 'a')],
          artistNames: const {'a': 'Muse', 'b': 'Blur'},
        )),
      );
      final vm = permanent();
      await vm.init();

      await vm.playFrom(1);

      expect(playedIds(name: 'Road trip'), ['2', '3']);
      verifyNever(
        () => playback.playList(
          any(),
          startIndex: any(named: 'startIndex'),
          name: any(named: 'name'),
          tracks: any(named: 'tracks'),
        ),
      );
    });

    test('tapping follows the order on screen (current sort)', () async {
      when(() => playlists.getPlaylistContent('perm1')).thenAnswer(
        (_) async => Result.ok((
          name: 'Road trip',
          coverUrl: null,
          tracks: [track('1', 'a'), track('2', 'b'), track('3', 'a')],
          artistNames: const {'a': 'Muse', 'b': 'Blur'},
        )),
      );
      final vm = permanent();
      await vm.init();
      vm.setSort(const SortOption(SortField.title, SortDirection.descending));

      await vm.playFrom(1); // Shown: 3, 2, 1.

      expect(playedIds(name: 'Road trip'), ['2', '1']);
    });

    test('tapping the last track plays only that track', () async {
      final vm = permanent();
      await vm.init();

      await vm.playFrom(1);

      expect(playedIds(name: 'Road trip'), ['2']);
    });

    test('an index outside the list does nothing', () async {
      final vm = permanent();
      await vm.init();

      await vm.playFrom(5);
      await vm.playFrom(-1);

      verifyNever(
        () => playback.playTracks(
          any(),
          startIndex: any(named: 'startIndex'),
          name: any(named: 'name'),
        ),
      );
    });

    test('a tap error shows a message', () async {
      when(
        () => playback.playTracks(
          any(),
          startIndex: any(named: 'startIndex'),
          name: any(named: 'name'),
        ),
      ).thenAnswer((_) async => Result.error(Exception('offline')));
      final vm = permanent();
      await vm.init();

      await vm.playFrom(0);

      expect(vm.errorMessage, 'Could not start playback.');
      expect(vm.starting, isFalse);
    });

    test('Shuffle plays the visible list with weights', () async {
      when(
        () => playback.playShuffled(
          any(),
          name: any(named: 'name'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) async => const Result.ok(null));

      final vm = permanent();
      await vm.init();
      vm.setFilters(FilterCriteria(artistIds: {'b'}));
      await vm.shuffle();

      final shuffled =
          verify(
                () => playback.playShuffled(
                  captureAny(),
                  name: 'Road trip',
                  mode: ShuffleMode.byLevels,
                ),
              ).captured.single
              as List<Track>;
      expect(shuffled.map((t) => t.id), ['2']);
      expect(vm.starting, isFalse);
      expect(vm.errorMessage, isNull);
    });

    test('Shuffle uses the saved mode; choosing one saves it and shuffles '
        '(FR-4.8)', () async {
      when(settings.getShuffleMode).thenAnswer((_) async => ShuffleMode.normal);
      when(
        () => playback.playShuffled(
          any(),
          name: any(named: 'name'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) async => const Result.ok(null));

      final vm = permanent();
      await vm.init();
      expect(vm.shuffleMode, ShuffleMode.normal);

      await vm.shuffle();
      verify(
        () => playback.playShuffled(
          any(),
          name: 'Road trip',
          mode: ShuffleMode.normal,
        ),
      ).called(1);

      await vm.shuffleWith(ShuffleMode.byLevels);
      expect(vm.shuffleMode, ShuffleMode.byLevels);
      verify(() => settings.setShuffleMode(ShuffleMode.byLevels)).called(1);
      verify(
        () => playback.playShuffled(
          any(),
          name: 'Road trip',
          mode: ShuffleMode.byLevels,
        ),
      ).called(1);

      // The same mode again: shuffles, nothing new to save.
      await vm.shuffleWith(ShuffleMode.byLevels);
      verifyNever(() => settings.setShuffleMode(any()));
    });

    test('the sort is remembered per playlist (FR-5.6)', () async {
      const byTitle = SortOption(SortField.title, SortDirection.ascending);
      when(() => settings.getPlaylistSort('playlist:perm1'))
          .thenAnswer((_) async => byTitle);

      final vm = permanent();
      await vm.init();
      // Applied before the first list is shown.
      expect(vm.sort, byTitle);
      expect(vm.isCustomized, isTrue);

      vm.setSort(SortOption.defaultOption);
      verify(
        () => settings.setPlaylistSort(
          'playlist:perm1',
          SortOption.defaultOption,
        ),
      ).called(1);

      vm.setSort(null);
      verify(() => settings.setPlaylistSort('playlist:perm1', null)).called(1);
    });

    test(
      'filters are not remembered: they belong to New subplaylist',
      () async {
        final vm = permanent();
        await vm.init();

        vm.setFilters(FilterCriteria(artistIds: {'b'}));

        verifyNever(() => settings.setPlaylistSort(any(), any()));
      },
    );

    test('a Shuffle error shows a message', () async {
      when(
        () => playback.playShuffled(
          any(),
          name: any(named: 'name'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) async => Result.error(Exception('offline')));

      final vm = permanent();
      await vm.init();
      await vm.shuffle();

      expect(vm.errorMessage, 'Could not start playback.');
      expect(vm.starting, isFalse);
    });

    test('refresh reads the playlist again', () async {
      final vm = permanent();
      await vm.init();
      await vm.sync();
      verify(() => playlists.getPlaylistContent('perm1')).called(2);
    });

    test('indexOfTrack finds the playing track among the visible ones '
        '(FR-11.11)', () async {
      final vm = permanent();
      await vm.init();

      expect(vm.indexOfTrack('2'), 1);
      expect(vm.indexOfTrack('9'), isNull);
      expect(vm.indexOfTrack(null), isNull);

      // Hidden by a filter: not in this list any more.
      vm.setFilters(FilterCriteria(artistIds: {'b'}));
      expect(vm.indexOfTrack('1'), isNull);
      expect(vm.indexOfTrack('2'), 0);
    });
  });

  group('remove from playlist', () {
    setUp(() {
      when(() => playlists.getPlaylistContent('perm1')).thenAnswer(
        (_) async => Result.ok((
          name: 'Road trip',
          coverUrl: null,
          tracks: [track('1', 'a'), track('2', 'b'), track('3', 'a')],
          artistNames: const {'a': 'Muse', 'b': 'Blur'},
        )),
      );
    });

    test('permanent: removes it in Spotify and from the list', () async {
      when(() => playlists.removeTrack(any(), any()))
          .thenAnswer((_) async => const Result.ok(null));
      final vm = permanent();
      await vm.init();
      final second = vm.tracks[1];

      expect(vm.canRemove, isTrue);
      expect(await vm.removeTrack(second), isNull);

      verify(() => playlists.removeTrack('perm1', second.uri)).called(1);
      verifyNever(() => library.removeFromMain(any()));
      expect([for (final t in vm.tracks) t.id], ['1', '3']);
      verify(() => playlists.getPlaylistContent('perm1')).called(1);
    });

    test('permanent: an error keeps the list and returns a message', () async {
      when(() => playlists.removeTrack(any(), any()))
          .thenAnswer((_) async => Result.error(Exception('offline')));
      final vm = permanent();
      await vm.init();

      expect(await vm.removeTrack(vm.tracks[0]), 'Could not remove the track.');
      expect(vm.tracks, hasLength(3));
    });

    test('main: removes it from the main playlist (FR-2.4)', () async {
      when(() => library.removeFromMain(any()))
          .thenAnswer((_) async => const Result.ok(null));
      final vm = PlaylistViewModel(
        library: library,
        levels: levels,
        playback: playback,
        playlists: playlists,
        settings: settings,
      );
      final song = track('1', 'a');

      expect(vm.canRemove, isTrue);
      expect(await vm.removeTrack(song), isNull);

      verify(() => library.removeFromMain(song)).called(1);
      verifyNever(() => playlists.removeTrack(any(), any()));
    });
  });

  group('main playlist', () {
    final tracks = [track('m1', 'a'), track('m2', 'a')];

    setUp(() {
      when(library.watchTracks).thenAnswer((_) => Stream.value(tracks));
      when(library.watchArtistNames)
          .thenAnswer((_) => Stream.value(const {'a': 'Muse'}));
      when(() => library.syncIfChanged())
          .thenAnswer((_) async => const Result.ok(false));
      when(library.getMainPlaylistInfo)
          .thenAnswer((_) async => (name: 'Mine', coverUrl: null));
    });

    PlaylistViewModel main() => PlaylistViewModel(
      library: library,
      levels: levels,
      playback: playback,
      playlists: playlists,
      settings: settings,
    );

    test('Play starts the playlist itself in order', () async {
      when(settings.getMainPlaylistId).thenAnswer((_) async => 'main1');
      final vm = main();
      await vm.init();

      await vm.play();

      verify(
        () => playback.playList(
          'spotify:playlist:main1',
          startIndex: 0,
          name: 'Mine',
          tracks: any(named: 'tracks'),
        ),
      ).called(1);
    });

    test(
      'Liked Songs cannot be a context: Play writes the list (FR-16.5)',
      () async {
        when(settings.getMainPlaylistId)
            .thenAnswer((_) async => MainPlaylist.likedSongsId);
        final vm = main();
        await vm.init();

        await vm.play();

        expect(playedIds(name: 'Mine'), ['m1', 'm2']);
        verifyNever(
          () => playback.playList(
            any(),
            startIndex: any(named: 'startIndex'),
            name: any(named: 'name'),
            tracks: any(named: 'tracks'),
          ),
        );
      },
    );
  });

  group('Liked page', () {
    final tracks = [
      track('l1', 'a'),
      track('l2', 'a'),
      track('l3', 'a'),
      track('l4', 'a'),
    ];

    setUp(() {
      when(library.watchTracks).thenAnswer((_) => Stream.value(tracks));
      when(library.watchArtistNames)
          .thenAnswer((_) => Stream.value(const {'a': 'Muse'}));
      when(() => library.syncIfChanged())
          .thenAnswer((_) async => const Result.ok(false));
      // l1 has no row (level 1), l2 is level 1, l3 is 2, l4 is 5.
      when(levels.watchLevels)
          .thenAnswer((_) => Stream.value(const {'l2': 1, 'l3': 2, 'l4': 5}));
      when(() => playlists.writePlaybackPlaylist(any()))
          .thenAnswer((_) async => const Result.ok('spotify:playlist:pb'));
    });

    Future<PlaylistViewModel> liked() async {
      final vm = PlaylistViewModel(
        isLiked: true,
        library: library,
        levels: levels,
        playback: playback,
        playlists: playlists,
        settings: settings,
      );
      await vm.init();
      return vm;
    }

    test('shows only main tracks with level 2–5', () async {
      final vm = await liked();

      expect(vm.isLiked, isTrue);
      expect(vm.isMain, isFalse);
      expect(vm.name, 'Liked');
      expect(vm.tracks.map((t) => t.id), ['l3', 'l4']);
      expect(vm.totalCount, 2);
      verifyNever(library.getMainPlaylistInfo);
    });

    test('the level filter only shows or hides tracks', () async {
      final vm = await liked();

      vm.toggleLevel(5);
      expect(vm.tracks.map((t) => t.id), ['l3']);
      expect(vm.shownLevels, {2, 3, 4});
      expect(vm.totalCount, 2);
      expect(vm.isCustomized, isFalse);

      vm.toggleLevel(5);
      expect(vm.tracks.map((t) => t.id), ['l3', 'l4']);
    });

    test('levels outside 2–5 cannot be toggled', () async {
      final vm = await liked();

      vm.toggleLevel(1);
      expect(vm.shownLevels, PlaylistViewModel.likedLevels);
    });

    test('Play writes the visible list (there is no Liked playlist)', () async {
      final vm = await liked();
      await vm.play();

      expect(playedIds(name: 'Liked'), ['l3', 'l4']);
      verifyNever(settings.getMainPlaylistId);
    });

    test('Shuffle uses the shown tracks (weights come from levels)', () async {
      when(
        () => playback.playShuffled(
          any(),
          name: any(named: 'name'),
          mode: any(named: 'mode'),
        ),
      ).thenAnswer((_) async => const Result.ok(null));
      final vm = await liked();
      vm.toggleLevel(2);

      await vm.shuffle();

      final shuffled =
          verify(
                () => playback.playShuffled(
                  captureAny(),
                  name: 'Liked',
                  mode: ShuffleMode.byLevels,
                ),
              ).captured.single
              as List<Track>;
      expect(shuffled.map((t) => t.id), ['l4']);
    });

    test(
      'levelOf is the level, or null when not in the main playlist',
      () async {
        final vm = await liked();

        expect(vm.levelOf(tracks[3]), 5);
        expect(vm.levelOf(tracks[1]), 1);
        expect(vm.levelOf(tracks[0]), isNull);
      },
    );

    test('setLevel saves the level without playing', () async {
      when(() => levels.setLevel(any(), any()))
          .thenAnswer((_) async => const Result.ok(null));
      final vm = await liked();

      expect(await vm.setLevel(tracks[2], 4), isNull);

      verify(() => levels.setLevel('l3', LikeLevel(4))).called(1);
      verifyNever(
        () => playback.playList(
          any(),
          name: any(named: 'name'),
          tracks: any(named: 'tracks'),
        ),
      );
    });

    test('addToQueue adds the track without playing', () async {
      when(() => playback.addToQueue(tracks[2]))
          .thenAnswer((_) async => const Result.ok(null));
      final vm = await liked();

      expect(await vm.addToQueue(tracks[2]), isNull);

      verify(() => playback.addToQueue(tracks[2])).called(1);
      verifyNever(
        () => playback.playList(
          any(),
          name: any(named: 'name'),
          tracks: any(named: 'tracks'),
        ),
      );
    });

    test('a failed addToQueue returns the playback message', () async {
      when(() => playback.addToQueue(tracks[0])).thenAnswer(
        (_) async =>
            const Result.error(PlaybackException(PlaybackErrorKind.noDevice)),
      );
      final vm = await liked();

      expect(await vm.addToQueue(tracks[0]), contains('No active Spotify'));
    });

    test('tracks cannot be removed from Liked', () async {
      final vm = await liked();

      expect(vm.canRemove, isFalse);
      expect(await vm.removeTrack(tracks[2]), isNull);
      verifyNever(() => library.removeFromMain(any()));
    });

    test('setLevel ignores tracks not in the main playlist', () async {
      final vm = await liked();

      await vm.setLevel(tracks[0], 3);
      verifyNever(() => levels.setLevel(any(), any()));
    });

    test('a failed setLevel returns a message', () async {
      when(() => levels.setLevel(any(), any()))
          .thenAnswer((_) async => Result.error(Exception('db')));
      final vm = await liked();

      expect(await vm.setLevel(tracks[2], 4), 'Could not save the level.');
    });

    test('a draft without filters is named Liked', () async {
      final vm = await liked();
      expect(vm.createDraft().name, 'Liked');
    });

    test('the draft rule keeps the shown levels as a filter', () async {
      final vm = await liked();
      expect(
        vm.createDraft().rule,
        SmartRule(source: SmartRule.liked, criteria: FilterCriteria.empty),
      );

      vm.toggleLevel(2);
      vm.toggleLevel(3);

      expect(
        vm.createDraft().rule,
        SmartRule(
          source: SmartRule.liked,
          criteria: FilterCriteria(levels: {4, 5}),
        ),
      );
    });
  });

  test('a Spotify playlist gives no rule: it cannot be smart', () async {
    when(() => playlists.getPlaylistContent('perm1'))
        .thenAnswer((_) async => Result.error(Exception('offline')));
    final vm = permanent();
    await vm.init();

    expect(vm.createDraft().rule, isNull);
  });

  test('a load error shows a message and an empty list', () async {
    when(() => playlists.getPlaylistContent('perm1'))
        .thenAnswer((_) async => Result.error(Exception('offline')));

    final vm = permanent();
    await vm.init();

    expect(vm.loaded, isTrue);
    expect(vm.tracks, isEmpty);
    expect(vm.errorMessage, isNotNull);
  });

  group('genre and artist playlists', () {
    Track multi(String id, List<String> artists, {String? cover}) => Track(
      id: id,
      uri: 'spotify:track:$id',
      name: id,
      artistIds: artists,
      albumId: 'al1',
      albumName: 'Album',
      duration: const Duration(minutes: 3),
      coverUrl: cover,
    );

    final tracks = [
      multi('t1', ['a'], cover: 'c1'),
      multi('t2', ['b', 'a'], cover: 'c2'), // a is featured
      multi('t3', ['b'], cover: 'c3'),
    ];
    late StreamController<Map<String, List<String>>> genres;

    setUp(() {
      genres = StreamController<Map<String, List<String>>>.broadcast();
      when(library.watchTracks).thenAnswer((_) => Stream.value(tracks));
      when(library.watchArtistNames)
          .thenAnswer((_) => Stream.value(const {'a': 'Muse', 'b': 'Blur'}));
      when(library.watchArtistGenres).thenAnswer((_) => genres.stream);
      when(() => library.syncIfChanged())
          .thenAnswer((_) async => const Result.ok(false));
      when(() => playlists.writePlaybackPlaylist(any()))
          .thenAnswer((_) async => const Result.ok('spotify:playlist:pb'));
    });
    tearDown(() => genres.close());

    PlaylistViewModel create({String? genre, String? artistId}) =>
        PlaylistViewModel(
          genre: genre,
          artistId: artistId,
          library: library,
          levels: levels,
          playback: playback,
          playlists: playlists,
          settings: settings,
        );

    /// Lets the streams deliver their events.
    Future<void> pump() => Future<void>.delayed(Duration.zero);

    test('genre: tracks with any artist of that genre', () async {
      final vm = create(genre: 'rock en español');
      await vm.init();
      genres.add(const {
        'a': ['rock en español'],
        'b': ['britpop'],
      });
      await pump();

      expect(vm.name, 'Rock en español');
      expect(vm.isMain, isFalse);
      expect(vm.isVirtual, isTrue);
      expect(vm.canAddMusic, isFalse);
      expect(vm.tracks.map((t) => t.id), ['t1', 't2']);
      expect(vm.coverUrls, ['c1', 'c2']);
      verifyNever(library.getMainPlaylistInfo);
    });

    test('genre: the list updates when enrichment finds genres', () async {
      final vm = create(genre: 'britpop');
      await vm.init();
      genres.add(const {});
      await pump();
      expect(vm.tracks, isEmpty);

      genres.add(const {
        'b': ['britpop'],
      });
      await pump();
      expect(vm.tracks.map((t) => t.id), ['t2', 't3']);
    });

    test('artist: own and featured tracks, named after the artist', () async {
      final vm = create(artistId: 'a');
      await vm.init();
      genres.add(const {});
      await pump();

      expect(vm.name, 'Muse');
      expect(vm.canAddMusic, isFalse);
      expect(vm.tracks.map((t) => t.id), ['t1', 't2']);
    });

    test('Play writes the list (there is no Spotify playlist)', () async {
      final vm = create(artistId: 'b');
      await vm.init();
      genres.add(const {});
      await pump();
      await vm.play();

      expect(playedIds(name: 'Blur'), ['t2', 't3']);
      verifyNever(settings.getMainPlaylistId);
    });

    test('a draft without filters is named after the genre', () async {
      final vm = create(genre: 'britpop');
      await vm.init();
      genres.add(const {
        'b': ['britpop'],
      });
      await pump();

      expect(vm.createDraft().name, 'Britpop');
    });

    test('the draft rule is the genre page plus its filters', () async {
      final vm = create(genre: 'britpop');
      await vm.init();
      genres.add(const {
        'b': ['britpop'],
      });
      await pump();
      vm.setFilters(FilterCriteria(levels: {5}));

      expect(
        vm.createDraft().rule,
        SmartRule(
          source: SmartRule.genre('britpop'),
          criteria: FilterCriteria(levels: {5}),
        ),
      );
    });

    test('main and permanent playlists can add music', () {
      expect(permanent().canAddMusic, isTrue);
    });
  });
}
