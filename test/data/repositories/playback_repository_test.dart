import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/playback_cover_repository.dart';
import 'package:playtier/data/repositories/playback_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/services/playback/playback_service.dart';
import 'package:playtier/domain/models/playback_device.dart';
import 'package:playtier/domain/models/playback_exception.dart';
import 'package:playtier/domain/models/playback_state.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/shuffle_mode.dart';
import 'package:playtier/domain/models/track.dart';

class MockCover extends Mock implements PlaybackCoverRepository {}

class MockPlaybackService extends Mock implements PlaybackService {}

class MockPlaylistRepository extends Mock implements PlaylistRepository {}

class MockLevelsRepository extends Mock implements LevelsRepository {}

const playbackContext = 'spotify:playlist:pb';

Track track(String id) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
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

/// Lets stream listeners and the async append run.
Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late MockPlaybackService service;
  late MockPlaylistRepository playlists;
  late MockLevelsRepository levels;
  late StreamController<PlaybackState?> player;
  late PlaybackRepository repository;

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    service = MockPlaybackService();
    playlists = MockPlaylistRepository();
    levels = MockLevelsRepository();
    player = StreamController<PlaybackState?>.broadcast();

    when(() => service.state).thenAnswer((_) => player.stream);
    when(() => service.playContext(any(), startIndex: any(named: 'startIndex')))
        .thenAnswer((_) async {});
    when(() => playlists.writePlaybackPlaylist(any()))
        .thenAnswer((_) async => const Result.ok(playbackContext));
    when(() => playlists.appendToPlaybackPlaylist(any()))
        .thenAnswer((_) async => const Result.ok(null));
    when(() => levels.watchLevels()).thenAnswer((_) => Stream.value({}));

    repository = PlaybackRepository(
      service,
      playlists: playlists,
      levels: levels,
      random: Random(1),
    );
  });

  tearDown(() async {
    await repository.stopShuffle();
    await player.close();
  });

  /// Uris written by `playShuffled` (the first round).
  List<String> writtenRound() =>
      verify(() => playlists.writePlaybackPlaylist(captureAny()))
              .captured
              .single
          as List<String>;

  test('playList plays the context from the given index', () async {
    final result = await repository.playList(
      'spotify:playlist:p1',
      startIndex: 2,
    );

    expect(result, isA<Ok<void>>());
    verify(() => service.playContext('spotify:playlist:p1', startIndex: 2))
        .called(1);
  });

  test('errors become Result.error instead of exceptions', () async {
    when(() => service.playContext(any(), startIndex: any(named: 'startIndex')))
        .thenThrow(const PlaybackException(PlaybackErrorKind.noDevice));

    final result = await repository.playList('spotify:playlist:p1');

    expect(result, isA<Error<void>>());
    final error = (result as Error<void>).error as PlaybackException;
    expect(error.kind, PlaybackErrorKind.noDevice);
  });

  test('simple commands also return Result.error', () async {
    when(service.pause)
        .thenThrow(const PlaybackException(PlaybackErrorKind.rejected));
    expect(await repository.pause(), isA<Error<void>>());
  });

  group('playShuffled', () {
    final tracks = [
      for (final id in ['A', 'B', 'C', 'D', 'E']) track(id),
    ];

    test('writes a weighted round and plays it from the start', () async {
      when(() => levels.watchLevels())
          .thenAnswer((_) => Stream.value({'A': 3}));

      final result = await repository.playShuffled(tracks);

      expect(result, isA<Ok<void>>());
      final round = writtenRound();
      expect(round, hasLength(7));
      expect(round.where((u) => u == 'spotify:track:A'), hasLength(3));
      verify(() => service.playContext(playbackContext, startIndex: 0))
          .called(1);
      expect(repository.isShuffleActive, isTrue);
    });

    test(
      'normal mode: every track once, levels are not read (FR-4.8)',
      () async {
        when(() => levels.watchLevels())
            .thenAnswer((_) => Stream.value({'A': 3, 'B': 5}));

        await repository.playShuffled(tracks, mode: ShuffleMode.normal);

        final round = writtenRound();
        expect(round, hasLength(5));
        expect(round.toSet(), hasLength(5));
        verifyNever(() => levels.watchLevels());
      },
    );

    test('normal mode also for the rounds added while playing', () async {
      when(() => levels.watchLevels())
          .thenAnswer((_) => Stream.value({'A': 3}));
      await repository.playShuffled(tracks, mode: ShuffleMode.normal);
      final round = writtenRound();

      player.add(playing(round[0]));
      player.add(playing(round[2]));
      await settle();

      final appended =
          verify(() => playlists.appendToPlaybackPlaylist(captureAny()))
                  .captured
                  .single
              as List<String>;
      expect(appended, hasLength(5));
      expect(appended.toSet(), hasLength(5));
      verifyNever(() => levels.watchLevels());
    });

    test('an empty list does nothing', () async {
      expect(await repository.playShuffled([]), isA<Ok<void>>());
      verifyNever(() => playlists.writePlaybackPlaylist(any()));
      expect(repository.isShuffleActive, isFalse);
    });

    test('a failed write returns the error and does not play', () async {
      when(() => playlists.writePlaybackPlaylist(any()))
          .thenAnswer((_) async => Result.error(Exception('offline')));

      expect(await repository.playShuffled(tracks), isA<Error<void>>());
      verifyNever(
        () => service.playContext(any(), startIndex: any(named: 'startIndex')),
      );
      expect(repository.isShuffleActive, isFalse);
    });

    test('appends a new round a few tracks before the end', () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();

      player.add(playing(round[0]));
      await settle();
      verifyNever(() => playlists.appendToPlaybackPlaylist(any()));

      // 5 tracks, cursor at 2 → 3 left = appendAhead.
      player.add(playing(round[2]));
      await settle();

      final appended =
          verify(() => playlists.appendToPlaybackPlaylist(captureAny()))
                  .captured
                  .single
              as List<String>;
      expect(appended, hasLength(5));
      expect(appended.first, isNot(round.last));
    });

    test('keeps appending rounds as playback continues', () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();
      player.add(playing(round[0]));
      await settle();
      player.add(playing(round[2]));
      await settle();
      final second =
          verify(() => playlists.appendToPlaybackPlaylist(captureAny()))
                  .captured
                  .single
              as List<String>;

      // Cursor at index 7 of 10 → 3 left.
      player.add(playing(round[3]));
      player.add(playing(round[4]));
      player.add(playing(second[0]));
      player.add(playing(second[1]));
      player.add(playing(second[2]));
      await settle();

      verify(() => playlists.appendToPlaybackPlaylist(any())).called(1);
    });

    test('old states before the round starts are ignored', () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();

      player.add(playing('spotify:track:old', contextUri: 'spotify:album:x'));
      await settle();

      expect(repository.isShuffleActive, isTrue);
      player.add(playing(round[0]));
      await settle();
      expect(repository.isShuffleActive, isTrue);
    });

    test('playing another context ends the session', () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();
      player.add(playing(round[0]));
      await settle();

      player.add(playing(round[1], contextUri: 'spotify:album:x'));
      await settle();

      expect(repository.isShuffleActive, isFalse);
      verifyNever(() => playlists.appendToPlaybackPlaylist(any()));
    });

    test('a track outside the queue ends the session', () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();
      player.add(playing(round[0]));
      await settle();

      player.add(playing('spotify:track:other', contextUri: null));
      await settle();

      expect(repository.isShuffleActive, isFalse);
    });

    test('playList ends the session', () async {
      await repository.playShuffled(tracks);

      await repository.playList('spotify:playlist:p1');

      expect(repository.isShuffleActive, isFalse);
    });

    test('a failed append is retried on the next player state', () async {
      when(() => playlists.appendToPlaybackPlaylist(any()))
          .thenAnswer((_) async => Result.error(Exception('offline')));
      await repository.playShuffled(tracks);
      final round = writtenRound();
      player.add(playing(round[0]));
      await settle();

      player.add(playing(round[2]));
      await settle();
      player.add(playing(round[3]));
      await settle();

      verify(() => playlists.appendToPlaybackPlaylist(any())).called(2);
      expect(repository.isShuffleActive, isTrue);
    });
  });

  group('contextNameOf', () {
    test('is the name given to playList while that context plays', () async {
      await repository.playList('spotify:playlist:p1', name: 'Road trip');

      expect(
        repository.contextNameOf(
          playing('spotify:track:A', contextUri: 'spotify:playlist:p1'),
        ),
        'Road trip',
      );
    });

    test('is null when Spotify plays another context', () async {
      await repository.playList('spotify:playlist:p1', name: 'Road trip');

      expect(
        repository.contextNameOf(
          playing('spotify:track:A', contextUri: 'spotify:album:x'),
        ),
        isNull,
      );
    });

    test('is kept when the context is unknown (Android)', () async {
      await repository.playList('spotify:playlist:p1', name: 'Road trip');

      expect(
        repository.contextNameOf(playing('spotify:track:A', contextUri: null)),
        'Road trip',
      );
    });

    test('playShuffled sets the name for the playback playlist', () async {
      await repository.playShuffled([track('A')], name: 'Main playlist');

      expect(
        repository.contextNameOf(playing('spotify:track:A')),
        'Main playlist',
      );
    });

    test('is not set when playback fails', () async {
      when(
        () => service.playContext(any(), startIndex: any(named: 'startIndex')),
      ).thenThrow(const PlaybackException(PlaybackErrorKind.noDevice));

      await repository.playList('spotify:playlist:p1', name: 'Road trip');

      expect(
        repository.contextNameOf(
          playing('spotify:track:A', contextUri: 'spotify:playlist:p1'),
        ),
        isNull,
      );
    });
  });

  group('playback cover', () {
    late MockCover cover;
    late PlaybackRepository withCover;

    setUp(() {
      cover = MockCover();
      when(() => cover.ensureUploaded(any())).thenAnswer((_) async {});
      withCover = PlaybackRepository(
        service,
        playlists: playlists,
        levels: levels,
        random: Random(1),
        cover: cover,
      );
    });

    tearDown(() => withCover.stopShuffle());

    test('is checked after writing the playback playlist', () async {
      await withCover.playTracks([track('A')]);
      await withCover.playShuffled([track('A'), track('B')]);

      verify(() => cover.ensureUploaded('pb')).called(2);
    });

    test(
      'is not touched when the write fails or for other playlists',
      () async {
        await withCover.playList('spotify:playlist:p1');
        when(() => playlists.writePlaybackPlaylist(any()))
            .thenAnswer((_) async => Result.error(Exception('offline')));
        await withCover.playTracks([track('A')]);

        verifyNever(() => cover.ensureUploaded(any()));
      },
    );
  });

  group('addToQueue', () {
    final tracks = [
      for (final id in ['A', 'B', 'C', 'D', 'E']) track(id),
    ];

    setUp(() {
      when(() => service.addToQueue(any())).thenAnswer((_) async {});
    });

    test('adds the track uri to Spotify\'s queue', () async {
      final result = await repository.addToQueue(track('Q'));

      expect(result, isA<Ok<void>>());
      verify(() => service.addToQueue('spotify:track:Q')).called(1);
    });

    test('errors become Result.error', () async {
      when(() => service.addToQueue(any()))
          .thenThrow(const PlaybackException(PlaybackErrorKind.noDevice));

      expect(await repository.addToQueue(track('Q')), isA<Error<void>>());
    });

    test('a queued track does not end the shuffle session', () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();
      player.add(playing(round[0]));
      await settle();

      await repository.addToQueue(track('Q'));
      // Several states while it plays (desktop polling), no context
      // (Android), then the round goes on.
      player.add(playing('spotify:track:Q'));
      player.add(playing('spotify:track:Q', contextUri: null));
      player.add(playing(round[1]));
      await settle();

      expect(repository.isShuffleActive, isTrue);
      verifyNever(() => playlists.appendToPlaybackPlaylist(any()));

      // The cursor did not move to the queued track: 3 left → append.
      player.add(playing(round[2]));
      await settle();
      verify(() => playlists.appendToPlaybackPlaylist(any())).called(1);
    });

    test('a queued track from the round keeps the cursor', () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();
      player.add(playing(round[0]));
      await settle();

      // Queue the last track of the round: playing it must not look like
      // a jump to the end (no early append).
      await repository.addToQueue(
        tracks.firstWhere((t) => t.uri == round.last),
      );
      player.add(playing(round.last));
      await settle();

      verifyNever(() => playlists.appendToPlaybackPlaylist(any()));
      expect(repository.isShuffleActive, isTrue);
    });

    test('a track that was not queued still ends the session', () async {
      await repository.playShuffled(tracks);
      final round = writtenRound();
      player.add(playing(round[0]));
      await settle();

      await repository.addToQueue(track('Q'));
      player.add(playing('spotify:track:other', contextUri: null));
      await settle();

      expect(repository.isShuffleActive, isFalse);
    });
  });

  group('playTracks', () {
    final tracks = [
      for (final id in ['A', 'B', 'C']) track(id),
    ];

    test('writes the tracks in order and plays them from startIndex', () async {
      final result = await repository.playTracks(
        tracks,
        startIndex: 1,
        name: 'Rock',
      );

      expect(result, isA<Ok<void>>());
      verify(
        () => playlists.writePlaybackPlaylist([
          'spotify:track:A',
          'spotify:track:B',
          'spotify:track:C',
        ]),
      ).called(1);
      verify(() => service.playContext(playbackContext, startIndex: 1))
          .called(1);
      expect(repository.contextNameOf(playing('spotify:track:B')), 'Rock');
    });

    test('a failed write returns the error and does not play', () async {
      when(() => playlists.writePlaybackPlaylist(any()))
          .thenAnswer((_) async => Result.error(Exception('offline')));

      expect(await repository.playTracks(tracks), isA<Error<void>>());
      verifyNever(
        () => service.playContext(any(), startIndex: any(named: 'startIndex')),
      );
    });

    test('ends a shuffle session', () async {
      await repository.playShuffled(tracks);
      await repository.playTracks(tracks);
      expect(repository.isShuffleActive, isFalse);
    });
  });

  group('starting the right list', () {
    const timeout = Duration(milliseconds: 50);
    final tracks = [
      for (final id in ['A', 'B', 'C', 'D', 'E']) track(id),
    ];
    late PlaybackRepository quick;

    setUp(() {
      quick = PlaybackRepository(
        service,
        playlists: playlists,
        levels: levels,
        random: Random(1),
        startTimeout: timeout,
      );
    });

    tearDown(() => quick.stopShuffle());

    Future<void> waitTimeouts(int n) =>
        Future<void>.delayed(timeout * n + const Duration(milliseconds: 25));

    void verifyStarts(int n) =>
        verify(() => service.playContext(playbackContext, startIndex: 0))
            .called(n);

    test('old playlist content: plays the playlist again', () async {
      await quick.playShuffled(tracks);
      final round = writtenRound();

      // Spotify keeps playing what the playback playlist had before.
      player.add(playing('spotify:track:old'));
      await waitTimeouts(1);
      verifyStarts(2);

      player.add(playing(round[0]));
      await waitTimeouts(3);
      verifyNever(
        () => service.playContext(any(), startIndex: any(named: 'startIndex')),
      );
    });

    test('the expected first track stops the check', () async {
      await quick.playShuffled(tracks);
      final round = writtenRound();

      player.add(playing(round[0]));
      await waitTimeouts(3);

      verifyStarts(1);
    });

    test('gives up after maxStartRetries', () async {
      await quick.playTracks(tracks);

      await waitTimeouts(PlaybackRepository.maxStartRetries + 3);

      verifyStarts(1 + PlaybackRepository.maxStartRetries);
    });

    test('playList of an existing playlist is not checked', () async {
      await quick.playList('spotify:playlist:p1');

      await waitTimeouts(3);

      verify(() => service.playContext('spotify:playlist:p1', startIndex: 0))
          .called(1);
    });

    test('the first player state is not missed (Android push)', () async {
      var written = <String>[];
      when(() => playlists.writePlaybackPlaylist(any())).thenAnswer((inv) {
        written = inv.positionalArguments.first as List<String>;
        return Future.value(const Result.ok(playbackContext));
      });
      // App Remote pushes the new track before playContext returns.
      when(
        () => service.playContext(any(), startIndex: any(named: 'startIndex')),
      ).thenAnswer((_) async => player.add(playing(written.first)));

      await quick.playShuffled(tracks);
      await settle();
      // 5 tracks, cursor at 2 → only counts if the round really started.
      player.add(playing(written[2]));
      await settle();

      verify(() => playlists.appendToPlaybackPlaylist(any())).called(1);
    });

    test('a new request replaces the one still preparing', () async {
      final firstWrite = Completer<Result<String>>();
      when(() => playlists.writePlaybackPlaylist(any()))
          .thenAnswer((_) => firstWrite.future);

      final shuffle = quick.playShuffled(tracks, name: 'Old');
      await settle();
      final play = quick.playList('spotify:playlist:p1', name: 'New');
      firstWrite.complete(const Result.ok(playbackContext));

      expect(await shuffle, isA<Ok<void>>());
      expect(await play, isA<Ok<void>>());
      verifyNever(
        () => service.playContext(
          playbackContext,
          startIndex: any(named: 'startIndex'),
        ),
      );
      verify(() => service.playContext('spotify:playlist:p1', startIndex: 0))
          .called(1);
      expect(quick.isShuffleActive, isFalse);
      expect(
        quick.contextNameOf(
          playing('spotify:track:A', contextUri: 'spotify:playlist:p1'),
        ),
        'New',
      );
    });

    test('two quick Shuffle taps play only the second round', () async {
      final firstWrite = Completer<Result<String>>();
      var writes = 0;
      when(() => playlists.writePlaybackPlaylist(any())).thenAnswer((_) {
        writes++;
        return writes == 1
            ? firstWrite.future
            : Future.value(const Result.ok(playbackContext));
      });

      final first = quick.playShuffled(tracks);
      await settle();
      final second = quick.playShuffled(tracks);
      firstWrite.complete(const Result.ok(playbackContext));
      await first;
      await second;

      verifyStarts(1);
      expect(quick.isShuffleActive, isTrue);
    });
  });

  group('devices', () {
    const pc = PlaybackDevice(id: 'pc', name: 'PC', type: 'Computer');

    test('getDevices returns the service devices', () async {
      when(service.getDevices).thenAnswer((_) async => [pc]);

      final result = await repository.getDevices();

      expect((result as Ok<List<PlaybackDevice>>).value, [pc]);
    });

    test('getDevices errors become Result.error', () async {
      when(service.getDevices)
          .thenThrow(const PlaybackException(PlaybackErrorKind.rejected));

      expect(await repository.getDevices(), isA<Error<List<PlaybackDevice>>>());
    });

    test('transferTo moves playback without ending the shuffle', () async {
      when(() => service.transferTo(any())).thenAnswer((_) async {});
      await repository.playShuffled([track('A'), track('B')]);

      expect(await repository.transferTo('pc'), isA<Ok<void>>());
      verify(() => service.transferTo('pc')).called(1);
      expect(repository.isShuffleActive, isTrue);
    });
  });
}
