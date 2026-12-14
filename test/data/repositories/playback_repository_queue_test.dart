import 'dart:async';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/play_queue_repository.dart';
import 'package:playtier/data/repositories/playback_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/repositories/shuffle_suggestions_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/playback/playback_service.dart';
import 'package:playtier/domain/models/playback_state.dart';
import 'package:playtier/domain/models/queue_item.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/search_result.dart';
import 'package:playtier/domain/models/shuffle_mode.dart';
import 'package:playtier/domain/models/track.dart';

class MockPlaybackService extends Mock implements PlaybackService {}

class MockPlaylistRepository extends Mock implements PlaylistRepository {}

class MockLevelsRepository extends Mock implements LevelsRepository {}

class MockSuggestions extends Mock implements ShuffleSuggestionsRepository {}

const playbackContext = 'spotify:playlist:pb';

Track track(String id) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: 'Song $id',
  artistIds: const ['a1'],
  albumId: 'al1',
  albumName: 'al1',
  duration: const Duration(minutes: 3),
);

PlaybackState playing(String uri, {String? contextUri = playbackContext}) =>
    PlaybackState(
      trackUri: uri,
      trackName: uri,
      artistNames: const [],
      albumName: '',
      duration: const Duration(minutes: 3),
      position: Duration.zero,
      isPlaying: true,
      updatedAt: DateTime(2026),
      contextUri: contextUri,
    );

/// Lets stream listeners and the database writes run.
Future<void> settle() async {
  for (var i = 0; i < 50; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// The Queue sheet's data (FR-18), fed by `PlaybackRepository` and the
/// player, with a real database for the saved queue.
void main() {
  late MockPlaybackService service;
  late MockPlaylistRepository playlists;
  late MockLevelsRepository levels;
  late StreamController<PlaybackState?> player;
  late AppDatabase db;
  late DateTime now;
  late PlayQueueRepository queue;
  late PlaybackRepository repository;

  final tracks = [
    for (final id in ['A', 'B', 'C', 'D', 'E']) track(id),
  ];

  setUpAll(() {
    registerFallbackValue(<String>[]);
    registerFallbackValue(<Track>[]);
  });

  setUp(() async {
    service = MockPlaybackService();
    playlists = MockPlaylistRepository();
    levels = MockLevelsRepository();
    player = StreamController<PlaybackState?>.broadcast();
    db = AppDatabase(NativeDatabase.memory());
    now = DateTime(2026, 12, 10, 20);

    when(() => service.state).thenAnswer((_) => player.stream);
    when(() => service.playContext(any(), startIndex: any(named: 'startIndex')))
        .thenAnswer((_) async {});
    when(() => playlists.writePlaybackPlaylist(any()))
        .thenAnswer((_) async => const Result.ok(playbackContext));
    when(() => playlists.appendToPlaybackPlaylist(any()))
        .thenAnswer((_) async => const Result.ok(null));
    when(() => levels.watchLevels()).thenAnswer((_) => Stream.value({}));
    when(() => service.addToQueue(any())).thenAnswer((_) async {});

    await db
        .into(db.artists)
        .insert(ArtistsCompanion.insert(id: 'a1', name: 'Muse'));
    queue = PlayQueueRepository(
      db: db,
      states: player.stream,
      clock: () => now,
    );
    await queue.load();
    repository = PlaybackRepository(
      service,
      playlists: playlists,
      levels: levels,
      random: Random(1),
      playQueue: queue,
    );
  });

  tearDown(() async {
    await repository.stopShuffle();
    await queue.dispose();
    await player.close();
    await db.close();
  });

  /// Uris written by `playShuffled` (the first round).
  List<String> writtenRound() =>
      verify(() => playlists.writePlaybackPlaylist(captureAny())).captured.last
          as List<String>;

  List<String> uris(List<QueueItem> items) => [
    for (final item in items) item.uri,
  ];

  group('smart shuffle (FR-19)', () {
    late MockSuggestions suggestions;
    final suggestion = SearchResult(
      track: track('S'),
      artistNames: const ['Someone'],
      inMain: false,
    );

    setUp(() {
      suggestions = MockSuggestions();
      when(() => suggestions.isAvailable).thenReturn(true);
      when(() => suggestions.load(any())).thenAnswer(
        (_) async => (suggestions: [suggestion], wait: null, error: null),
      );
      when(() => suggestions.dismiss(any())).thenAnswer((_) async {});
      when(service.next).thenAnswer((_) async {});
      repository = PlaybackRepository(
        service,
        playlists: playlists,
        levels: levels,
        random: Random(1),
        playQueue: queue,
        suggestions: suggestions,
      );
    });

    test('a suggestion after 4 tracks, marked in the queue', () async {
      await repository.playShuffled(tracks, mode: ShuffleMode.smart);

      final round = writtenRound();
      expect(round.length, 6);
      expect(round[4], 'spotify:track:S');
      final item = queue.current.items[4];
      expect(item.suggested, isTrue);
      expect(item.artists, 'Someone', reason: 'not in the library');
      expect(queue.current.items.first.suggested, isFalse);
      expect(repository.isSuggestion('spotify:track:S'), isTrue);
      expect(repository.isSuggestion('spotify:track:A'), isFalse);
      verify(() => suggestions.load(tracks)).called(1);
      expect(repository.lastSuggestions?.suggestions, [suggestion]);
    });

    test('"Not interested" saves it and skips it', () async {
      await repository.playShuffled(tracks, mode: ShuffleMode.smart);

      await repository.dismissSuggestion('S');

      verify(() => suggestions.dismiss('S')).called(1);
      verify(service.next).called(1);
      expect(repository.isSuggestion('spotify:track:S'), isFalse);
    });

    test('without the token it is the same mode without suggestions '
        '(FR-19.4)', () async {
      when(() => suggestions.isAvailable).thenReturn(false);
      when(() => levels.watchLevels())
          .thenAnswer((_) => Stream.value({'A': 3}));

      await repository.playShuffled(tracks, mode: ShuffleMode.smart);

      expect(writtenRound().length, tracks.length + 2, reason: 'by levels');
      verifyNever(() => suggestions.load(any()));
    });

    test('the simple smart shuffle ignores levels', () async {
      when(() => levels.watchLevels())
          .thenAnswer((_) => Stream.value({'A': 3}));

      await repository.playShuffled(tracks, mode: ShuffleMode.smartSimple);

      final round = writtenRound();
      expect(round.length, tracks.length + 1, reason: '5 once + 1 suggestion');
      expect(round.where((u) => u == 'spotify:track:A'), hasLength(1));
      expect(round, contains('spotify:track:S'));
    });

    test('the smart shuffle by levels repeats by level', () async {
      when(() => levels.watchLevels())
          .thenAnswer((_) => Stream.value({'A': 3}));

      await repository.playShuffled(tracks, mode: ShuffleMode.smart);

      final round = writtenRound();
      expect(round.where((u) => u == 'spotify:track:A'), hasLength(3));
      expect(round, contains('spotify:track:S'));
    });
  });

  test('a shuffle shows its round from the first track', () async {
    await repository.playShuffled(tracks, name: 'Rock');

    final q = queue.current;
    expect(uris(q.items), writtenRound());
    expect(q.cursor, 0);
    expect(q.name, 'Rock');
    expect(q.contextUri, playbackContext);
    expect(q.canJump, isTrue);
    // Artist names come from the library.
    expect(q.items.first.artists, 'Muse');
  });

  test('the queue follows the player, with 0 Spotify calls', () async {
    await repository.playShuffled(tracks);
    final round = writtenRound();

    player.add(playing(round[0]));
    player.add(playing(round[1]));
    await settle();

    expect(queue.current.cursor, 1);
    expect(uris(queue.current.upNext), round.sublist(2));
    verify(
      () => service.playContext(any(), startIndex: any(named: 'startIndex')),
    ).called(1);
  });

  test('old states right after a start are ignored', () async {
    await repository.playShuffled(tracks);
    final round = writtenRound();

    // A desktop poll still reports a track of the old list.
    player.add(playing(round[3]));
    await settle();
    expect(queue.current.cursor, 0);
    expect(queue.current.lost, isFalse);

    player.add(playing(round[0]));
    player.add(playing(round[1]));
    await settle();
    expect(queue.current.cursor, 1);
  });

  test(
    'if the first track never shows up, it follows the player again',
    () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();

      now = now.add(PlayQueueRepository.startGrace);
      player.add(playing(round[2]));
      await settle();

      expect(queue.current.cursor, 2);
    },
  );

  test('a new round written near the end is added to the queue', () async {
    await repository.playShuffled(tracks);
    final round = writtenRound();

    player.add(playing(round[0]));
    player.add(playing(round[round.length - 2]));
    await settle();

    final appended =
        verify(() => playlists.appendToPlaybackPlaylist(captureAny()))
                .captured
                .single
            as List<String>;
    expect(uris(queue.current.items), [...round, ...appended]);
  });

  test('tap to play (playTracks) starts the queue at that track', () async {
    await repository.playTracks(tracks, startIndex: 2, name: 'Rock');

    expect(uris(queue.current.items), [for (final t in tracks) t.uri]);
    expect(queue.current.cursor, 2);
    expect(uris(queue.current.upNext), ['spotify:track:D', 'spotify:track:E']);
  });

  test('Play of a Spotify playlist shows it, but cannot jump', () async {
    await repository.playList('spotify:playlist:p1', tracks: tracks);

    expect(queue.current.contextUri, 'spotify:playlist:p1');
    expect(queue.current.canJump, isFalse);

    expect(await repository.jumpTo(3), isA<Ok<void>>());
    verify(
      () => service.playContext(any(), startIndex: any(named: 'startIndex')),
    ).called(1); // Only the first Play.
  });

  test('Play without the tracks leaves the queue empty', () async {
    await repository.playShuffled(tracks);
    await repository.playList('spotify:playlist:p1');

    expect(queue.current.isEmpty, isTrue);
  });

  test('jumpTo plays that track and the shuffle goes on from it', () async {
    await repository.playShuffled(tracks);
    final round = writtenRound();
    player.add(playing(round[0]));
    await settle();

    expect(await repository.jumpTo(3), isA<Ok<void>>());
    verify(() => service.playContext(playbackContext, startIndex: 3)).called(1);
    expect(queue.current.cursor, 3);

    // An old poll of the previous track, then the jumped-to track.
    player.add(playing(round[0]));
    player.add(playing(round[3]));
    await settle();

    expect(repository.isShuffleActive, isTrue);
    expect(queue.current.cursor, 3);
  });

  test('"Add to queue" tracks show first and leave when they play', () async {
    await repository.playShuffled(tracks);
    final round = writtenRound();
    player.add(playing(round[0]));
    await settle();

    await repository.addToQueue(track('Q'));
    await settle();
    expect(uris(queue.current.queued), ['spotify:track:Q']);

    player.add(playing('spotify:track:Q'));
    player.add(playing('spotify:track:Q', contextUri: null));
    await settle();
    expect(queue.current.queued, isEmpty);
    expect(queue.current.cursor, 0);

    player.add(playing(round[1]));
    await settle();
    expect(queue.current.cursor, 1);
  });

  group('"Add to queue" tracks after a restart', () {
    late List<String> round;

    /// Shuffle at round[0], Q added, then the app closes and opens again.
    Future<PlayQueueRepository> addQAndReopen() async {
      await repository.playShuffled(tracks);
      round = writtenRound();
      player.add(playing(round[0]));
      await settle();
      await repository.addToQueue(track('Q'));
      await settle();

      final reopened = PlayQueueRepository(db: db, states: player.stream);
      addTearDown(reopened.dispose);
      await reopened.load();
      return reopened;
    }

    test('are still listed', () async {
      final reopened = await addQAndReopen();

      expect(uris(reopened.current.queued), ['spotify:track:Q']);
      expect(reopened.current.cursor, 0);
    });

    test('leave the list when they play', () async {
      final reopened = await addQAndReopen();

      player.add(playing('spotify:track:Q', contextUri: null));
      await settle();
      expect(reopened.current.queued, isEmpty);

      // Saved: a second restart does not bring it back.
      final again = PlayQueueRepository(db: db, states: player.stream);
      addTearDown(again.dispose);
      await again.load();
      expect(again.current.queued, isEmpty);
    });

    test('are dropped when the list moved on: they already played', () async {
      final reopened = await addQAndReopen();

      // Spotify played Q and then the next tracks while the app was closed.
      player.add(playing(round[2], contextUri: null));
      await settle();

      expect(reopened.current.queued, isEmpty);
      expect(reopened.current.cursor, 2);
    });
  });

  test('"previous" keeps the "Add to queue" tracks', () async {
    await repository.playShuffled(tracks);
    final round = writtenRound();
    player.add(playing(round[0]));
    player.add(playing(round[1]));
    await settle();
    await repository.addToQueue(track('Q'));
    await settle();

    player.add(playing(round[0]));
    await settle();

    expect(queue.current.cursor, 0);
    expect(uris(queue.current.queued), ['spotify:track:Q']);
  });

  test('something else plays: the position is unknown (lost)', () async {
    await repository.playShuffled(tracks);
    final round = writtenRound();
    player.add(playing(round[0]));
    await settle();

    player.add(playing('spotify:track:X', contextUri: 'spotify:album:x'));
    await settle();
    expect(queue.current.lost, isTrue);
    expect(queue.current.upNext, isEmpty);

    // Back to the round: found again.
    player.add(playing(round[2]));
    await settle();
    expect(queue.current.lost, isFalse);
    expect(queue.current.cursor, 2);
  });

  test(
    'listens to the player only while logged in; logout forgets it',
    () async {
      final loggedIn = ValueNotifier(false);
      final other = StreamController<PlaybackState?>.broadcast();
      addTearDown(other.close);
      final gated = PlayQueueRepository(
        db: db,
        states: other.stream,
        loggedIn: loggedIn,
      );
      addTearDown(gated.dispose);

      // App start, before login: no listener, so desktop does not poll.
      await gated.load();
      expect(other.hasListener, isFalse);

      loggedIn.value = true;
      expect(other.hasListener, isTrue);
      await gated.start(tracks, contextUri: playbackContext, name: 'Rock');

      loggedIn.value = false;
      await settle();
      expect(other.hasListener, isFalse);
      expect(gated.current.isEmpty, isTrue);
    },
  );

  test('after a restart the saved queue finds the current track '
      '(FR-18.4)', () async {
    await repository.playShuffled(tracks, name: 'Rock');
    final round = writtenRound();
    player.add(playing(round[0]));
    player.add(playing(round[1]));
    await settle();

    // The app closes; Spotify plays on; the app opens again.
    final reopened = PlayQueueRepository(db: db, states: player.stream);
    addTearDown(reopened.dispose);
    await reopened.load();
    expect(uris(reopened.current.items), round);
    expect(reopened.current.cursor, 1);
    expect(reopened.current.name, 'Rock');

    player.add(playing(round[4], contextUri: null)); // Android: no context.
    await settle();
    expect(reopened.current.cursor, 4);
  });
}
