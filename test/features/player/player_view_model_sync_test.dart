import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/playback_repository.dart';
import 'package:playtier/domain/models/playback_exception.dart';
import 'package:playtier/domain/models/playback_state.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/features/player/player_view_model.dart';

class MockPlayback extends Mock implements PlaybackRepository {}

class MockLevels extends Mock implements LevelsRepository {}

class MockLibrary extends Mock implements LibraryRepository {}

final start = DateTime(2026, 1, 1, 12);

/// Track [uri] at [position] read at [at].
PlaybackState stateAt(
  Duration position, {
  bool isPlaying = true,
  DateTime? at,
  String uri = 'spotify:track:t1',
}) =>
    PlaybackState(
      trackUri: uri,
      trackName: 'Song',
      artistNames: const ['Muse'],
      albumName: 'Album',
      duration: const Duration(minutes: 4),
      position: position,
      isPlaying: isPlaying,
      updatedAt: at ?? start,
    );

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late MockPlayback playback;
  late StreamController<PlaybackState?> player;
  late ValueNotifier<bool> loggedIn;
  late DateTime now;
  late PlayerViewModel vm;

  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(stateAt(Duration.zero));
  });

  setUp(() async {
    playback = MockPlayback();
    final levels = MockLevels();
    player = StreamController<PlaybackState?>.broadcast();
    loggedIn = ValueNotifier(true);
    now = start;
    when(() => playback.state).thenAnswer((_) => player.stream);
    when(() => playback.contextNameOf(any())).thenReturn(null);
    when(playback.pause).thenAnswer((_) async => const Result.ok(null));
    when(playback.resume).thenAnswer((_) async => const Result.ok(null));
    when(() => playback.seek(any()))
        .thenAnswer((_) async => const Result.ok(null));
    when(levels.watchLevels).thenAnswer((_) => const Stream.empty());

    vm = PlayerViewModel(
      playback: playback,
      levels: levels,
      library: MockLibrary(),
      loggedIn: loggedIn,
      clock: () => now,
    )..init();
    player.add(stateAt(const Duration(minutes: 1)));
    await settle();
  });

  tearDown(() async {
    vm.dispose();
    loggedIn.dispose();
    await player.close();
  });

  test('seek moves the position before Spotify answers', () async {
    final answer = Completer<Result<void>>();
    when(() => playback.seek(any())).thenAnswer((_) => answer.future);

    final done = vm.seek(const Duration(minutes: 3));
    expect(vm.position, const Duration(minutes: 3));

    answer.complete(const Result.ok(null));
    expect(await done, isNull);
    expect(vm.position, const Duration(minutes: 3));
  });

  test('pause shows at once, before Spotify answers', () async {
    final answer = Completer<Result<void>>();
    when(playback.pause).thenAnswer((_) => answer.future);
    now = start.add(const Duration(seconds: 10));

    final done = vm.togglePlayPause();
    expect(vm.isPlaying, isFalse);
    expect(vm.position, const Duration(minutes: 1, seconds: 10));

    answer.complete(const Result.ok(null));
    await done;
    now = start.add(const Duration(seconds: 40));
    expect(vm.position, const Duration(minutes: 1, seconds: 10));
  });

  test('a poll with the old position right after a seek is ignored',
      () async {
    await vm.seek(const Duration(minutes: 3));

    now = start.add(const Duration(seconds: 1));
    player.add(stateAt(const Duration(minutes: 1, seconds: 1), at: now));
    await settle();

    expect(vm.position, const Duration(minutes: 3, seconds: 1));
  });

  test('a poll saying "still playing" right after pause is ignored',
      () async {
    await vm.togglePlayPause();

    now = start.add(const Duration(seconds: 1));
    player.add(stateAt(const Duration(minutes: 1, seconds: 1), at: now));
    await settle();

    expect(vm.isPlaying, isFalse);
  });

  test('a poll that confirms the seek is used and ends the window', () async {
    await vm.seek(const Duration(minutes: 3));

    now = start.add(const Duration(seconds: 1));
    // Spotify's own position (a bit behind: network delay) is accepted.
    final confirmed = stateAt(
      const Duration(minutes: 3, milliseconds: 600),
      at: now,
    );
    player.add(confirmed);
    await settle();
    expect(vm.state, same(confirmed));

    // Window ended: a real change (e.g. seek from another device) shows.
    player.add(stateAt(const Duration(seconds: 20), at: now));
    await settle();
    expect(vm.position, const Duration(seconds: 20));
  });

  test('after staleStateWindow, polls are trusted again', () async {
    await vm.seek(const Duration(minutes: 3));

    now = start.add(
      PlayerViewModel.staleStateWindow + const Duration(milliseconds: 1),
    );
    player.add(stateAt(const Duration(minutes: 1), at: now));
    await settle();

    expect(vm.position, const Duration(minutes: 1));
  });

  test('another track is shown at once', () async {
    await vm.seek(const Duration(minutes: 3));

    player.add(stateAt(Duration.zero, uri: 'spotify:track:t2'));
    await settle();

    expect(vm.state?.trackUri, 'spotify:track:t2');
  });

  test('a failed seek goes back to the previous position', () async {
    when(() => playback.seek(any())).thenAnswer(
      (_) async =>
          const Result.error(PlaybackException(PlaybackErrorKind.rejected)),
    );

    final message = await vm.seek(const Duration(minutes: 3));

    expect(message, isNotNull);
    expect(vm.position, const Duration(minutes: 1));

    // No window after a failure: the next poll is used.
    player.add(stateAt(const Duration(minutes: 1, seconds: 5)));
    await settle();
    expect(vm.position, const Duration(minutes: 1, seconds: 5));
  });
}