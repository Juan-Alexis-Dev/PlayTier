import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/genre_repository.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/play_queue_repository.dart';
import 'package:playtier/data/repositories/playback_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/domain/engines/virtual_playlists.dart';
import 'package:playtier/domain/models/home_playlists_option.dart';
import 'package:playtier/domain/models/play_queue.dart';
import 'package:playtier/domain/models/playlist_summary.dart';
import 'package:playtier/domain/models/queue_item.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/shuffle_mode.dart';
import 'package:playtier/domain/models/track.dart';
import 'package:playtier/features/home/home_view_model.dart';

class MockLibrary extends Mock implements LibraryRepository {}

class MockGenres extends Mock implements GenreRepository {}

class MockLevels extends Mock implements LevelsRepository {}

class MockPlaylists extends Mock implements PlaylistRepository {}

class MockSettings extends Mock implements SettingsRepository {}

class MockPlayback extends Mock implements PlaybackRepository {}

class MockQueue extends Mock implements PlayQueueRepository {}

Track track(String id, {int minutes = 3}) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
  artistIds: const ['a'],
  albumId: 'al',
  albumName: 'Album',
  duration: Duration(minutes: minutes),
);

VirtualPlaylist virtual(String id, int count) =>
    (id: id, name: id, trackCount: count, coverUrls: const <String>[]);

QueueItem item(String id) => QueueItem(
  id: id,
  uri: 'spotify:track:$id',
  name: 'Song $id',
  artists: 'Artist',
  duration: const Duration(minutes: 3),
);

void main() {
  late MockLibrary library;
  late MockPlayback playback;
  late MockQueue queue;
  late StreamController<List<Track>> tracks;
  late StreamController<List<VirtualPlaylist>> genres;
  late StreamController<PlayQueue> queueChanges;
  late HomeViewModel vm;

  setUpAll(() {
    registerFallbackValue(<Track>[]);
    registerFallbackValue(ShuffleMode.byLevels);
    registerFallbackValue(HomePlaylistsOption.appOnly);
  });

  setUp(() {
    library = MockLibrary();
    playback = MockPlayback();
    queue = MockQueue();
    final genreRepo = MockGenres();
    final levels = MockLevels();
    final playlists = MockPlaylists();
    final settings = MockSettings();
    tracks = StreamController();
    genres = StreamController();
    queueChanges = StreamController();
    addTearDown(tracks.close);
    addTearDown(genres.close);
    addTearDown(queueChanges.close);

    when(() => library.watchTrackCount()).thenAnswer((_) => Stream.value(3));
    when(() => library.watchTracks()).thenAnswer((_) => tracks.stream);
    when(() => library.watchGenrePlaylists()).thenAnswer((_) => genres.stream);
    when(
      () => library.watchArtistPlaylists(),
    ).thenAnswer((_) => const Stream.empty());
    when(
      () => library.getMainPlaylistInfo(),
    ).thenAnswer((_) async => (name: 'Mine', coverUrl: null));
    when(
      () => library.syncIfChanged(),
    ).thenAnswer((_) async => const Result.ok(false));
    when(
      () => genreRepo.enrichMissing(),
    ).thenAnswer((_) async => const Result.ok(0));
    when(() => levels.watchLikedCount()).thenAnswer((_) => Stream.value(0));
    when(
      () => playlists.watchAppPlaylistChanges(),
    ).thenAnswer((_) => const Stream.empty());
    when(
      () => playlists.getHomePlaylists(
        option: any(named: 'option'),
        mainPlaylistId: any(named: 'mainPlaylistId'),
      ),
    ).thenAnswer((_) async => const Result.ok(<PlaylistSummary>[]));
    when(
      () => settings.watchHomeSettings(),
    ).thenAnswer((_) => const Stream.empty());
    when(
      () => settings.getHomePlaylistsOption(),
    ).thenAnswer((_) async => HomePlaylistsOption.appOnly);
    when(() => settings.getMainPlaylistId()).thenAnswer((_) async => 'main');
    when(() => queue.current).thenReturn(PlayQueue.empty);
    when(() => queue.watch()).thenAnswer((_) => queueChanges.stream);

    vm = HomeViewModel(
      library: library,
      genres: genreRepo,
      levels: levels,
      playlists: playlists,
      settings: settings,
      playback: playback,
      queue: queue,
    );
  });
  tearDown(() => vm.dispose());

  test('summary: length and the top 5 genres, from local data', () async {
    await vm.init();
    expect(vm.tracksLoaded, isFalse);

    tracks.add([track('1', minutes: 50), track('2', minutes: 40)]);
    genres.add([for (var i = 6; i > 0; i--) virtual('g$i', i)]);
    await pumpEventQueue();

    expect(vm.tracksLoaded, isTrue);
    expect(vm.totalDuration, const Duration(minutes: 90));
    expect(vm.topGenres.map((g) => g.id), ['g6', 'g5', 'g4', 'g3', 'g2']);
  });

  test('quick shuffle plays the whole main playlist in that mode', () async {
    when(
      () => playback.playShuffled(
        any(),
        name: any(named: 'name'),
        mode: any(named: 'mode'),
      ),
    ).thenAnswer((_) async => const Result.ok(null));
    await vm.init();
    final main = [track('1'), track('2')];
    tracks.add(main);
    await pumpEventQueue();

    expect(await vm.shuffleMain(ShuffleMode.normal), isNull);

    verify(
      () => playback.playShuffled(main, name: 'Mine', mode: ShuffleMode.normal),
    ).called(1);
    expect(vm.starting, isNull);
  });

  test('no main tracks yet: quick shuffle does nothing', () async {
    await vm.init();
    expect(vm.canShuffleMain, isFalse);
    expect(await vm.shuffleMain(ShuffleMode.byLevels), isNull);
    verifyNever(
      () => playback.playShuffled(
        any(),
        name: any(named: 'name'),
        mode: any(named: 'mode'),
      ),
    );
  });

  test('"Continue" is the current track of the last round', () async {
    when(() => playback.jumpTo(any())).thenAnswer((_) async {
      return const Result.ok(null);
    });
    await vm.init();
    expect(vm.continueItem, isNull);

    queueChanges.add(
      PlayQueue(
        items: [item('1'), item('2')],
        cursor: 1,
        contextUri: 'spotify:playlist:p',
        name: 'Rock',
      ),
    );
    await pumpEventQueue();

    expect(vm.continueItem?.id, '2');
    expect(vm.continueFrom, 'Rock');
    expect(await vm.resume(), isNull);
    verify(() => playback.jumpTo(1)).called(1);
  });

  test('a lost or Spotify-only queue cannot be continued', () async {
    await vm.init();
    queueChanges.add(
      PlayQueue(
        items: [item('1')],
        contextUri: 'spotify:playlist:p',
        lost: true,
      ),
    );
    await pumpEventQueue();
    expect(vm.continueItem, isNull);

    queueChanges.add(
      PlayQueue(
        items: [item('1')],
        contextUri: 'spotify:playlist:p',
        canJump: false,
      ),
    );
    await pumpEventQueue();
    expect(vm.continueItem, isNull);
  });
}
