import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/lyrics_repository.dart';
import 'package:playtier/domain/models/lyrics.dart';
import 'package:playtier/domain/models/playback_state.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/features/lyrics/lyrics_view_model.dart';
import 'package:playtier/features/player/player_view_model.dart';

class MockLyrics extends Mock implements LyricsRepository {}

/// Player whose state the test sets; every other member is unused.
class FakePlayer extends ChangeNotifier implements PlayerViewModel {
  @override
  PlaybackState? state;

  @override
  String? contextName;

  void emit(PlaybackState? value) {
    state = value;
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final start = DateTime(2026, 1, 1, 12);

PlaybackState playing(String id, {bool isPlaying = true}) => PlaybackState(
  trackUri: 'spotify:track:$id',
  trackName: 'Song $id',
  artistNames: const ['Muse'],
  albumName: 'Album',
  duration: const Duration(minutes: 4),
  position: Duration.zero,
  isPlaying: isPlaying,
  updatedAt: start,
);

const synced = Lyrics.synced([
  LyricLine(Duration(seconds: 1), 'one'),
  LyricLine(Duration(seconds: 3), 'two'),
  LyricLine(Duration(seconds: 6), 'three'),
]);

/// Lets pending futures and listeners run.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late MockLyrics repo;
  late FakePlayer player;
  late DateTime now;
  late LyricsViewModel vm;

  setUpAll(() => registerFallbackValue(playing('fallback')));

  setUp(() {
    repo = MockLyrics();
    player = FakePlayer();
    now = start;
    when(() => repo.get(any()))
        .thenAnswer((_) async => const Result.ok(synced));
  });
  tearDown(() {
    vm.dispose();
    player.dispose();
  });

  LyricsViewModel create({Duration tick = const Duration(hours: 1)}) =>
      vm = LyricsViewModel(
        lyrics: repo,
        player: player,
        clock: () => now,
        tick: tick,
      )..init();

  test('nothing playing: no track and no request', () async {
    create();
    await settle();

    expect(vm.track, isNull);
    expect(vm.lyrics, isNull);
    verifyNever(() => repo.get(any()));
  });

  test('loads the lyrics of the current track', () async {
    player.state = playing('t1');
    create();
    expect(vm.loading, isTrue);
    await settle();

    expect(vm.loading, isFalse);
    expect(vm.lyrics, synced);
    verify(
      () => repo.get(
        any(
          that: isA<PlaybackState>().having(
            (s) => s.trackUri,
            'uri',
            'spotify:track:t1',
          ),
        ),
      ),
    ).called(1);
  });

  test('current line follows the interpolated position', () async {
    player.state = playing('t1');
    create();
    await settle();

    expect(vm.currentLine, isNull); // 0 s: before the first line
    now = start.add(const Duration(milliseconds: 1500));
    expect(vm.currentLine, 0);
    now = start.add(const Duration(seconds: 4));
    expect(vm.currentLine, 1);
    now = start.add(const Duration(minutes: 3));
    expect(vm.currentLine, 2);
  });

  test('paused: the position does not move', () async {
    player.state = playing('t1', isPlaying: false);
    create();
    await settle();

    now = start.add(const Duration(seconds: 30));
    expect(vm.currentLine, isNull);
  });

  test('plain lyrics have no current line', () async {
    when(() => repo.get(any()))
        .thenAnswer((_) async => const Result.ok(Lyrics.plain('text')));
    player.state = playing('t1');
    create();
    await settle();

    now = start.add(const Duration(seconds: 10));
    expect(vm.lyrics?.isSynced, isFalse);
    expect(vm.currentLine, isNull);
  });

  test('no lyrics: lyrics is null without error', () async {
    when(() => repo.get(any())).thenAnswer((_) async => const Result.ok(null));
    player.state = playing('t1');
    create();
    await settle();

    expect(vm.lyrics, isNull);
    expect(vm.error, isNull);
    expect(vm.loading, isFalse);
  });

  test('a new track loads again; the old answer is ignored', () async {
    final slow = Completer<Result<Lyrics?>>();
    when(() => repo.get(any())).thenAnswer((_) => slow.future);
    player.state = playing('t1');
    create();

    when(() => repo.get(any()))
        .thenAnswer((_) async => const Result.ok(Lyrics.plain('t2 text')));
    player.emit(playing('t2'));
    await settle();
    slow.complete(const Result.ok(synced));
    await settle();

    expect(vm.track?.trackUri, 'spotify:track:t2');
    expect(vm.lyrics, const Lyrics.plain('t2 text'));
  });

  test('player updates of the same track do not reload', () async {
    player.state = playing('t1');
    create();
    await settle();

    player.emit(playing('t1', isPlaying: false));
    player.emit(playing('t1'));
    await settle();

    verify(() => repo.get(any())).called(1);
  });

  test('error shows a message; retry loads again', () async {
    when(() => repo.get(any()))
        .thenAnswer((_) async => Result.error(Exception('offline')));
    player.state = playing('t1');
    create();
    await settle();

    expect(vm.error, isNotNull);
    expect(vm.lyrics, isNull);

    when(() => repo.get(any()))
        .thenAnswer((_) async => const Result.ok(synced));
    await vm.retry();

    expect(vm.error, isNull);
    expect(vm.lyrics, synced);
  });

  test('the timer notifies only when the line changes', () async {
    player.state = playing('t1');
    create(tick: const Duration(milliseconds: 5));
    await settle();
    var notifications = 0;
    vm.addListener(() => notifications++);

    now = start.add(const Duration(milliseconds: 1200));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(notifications, 1);

    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(notifications, 1); // same line, no new notification

    now = start.add(const Duration(seconds: 3));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(notifications, 2);
  });

  test('nothing playing after a track clears the lyrics', () async {
    player.state = playing('t1');
    create();
    await settle();

    player.emit(null);
    expect(vm.track, isNull);
    expect(vm.lyrics, isNull);
  });
}
