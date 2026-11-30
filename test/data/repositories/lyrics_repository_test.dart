import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/lyrics_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/lrclib/lrclib_api_exception.dart';
import 'package:playtier/data/services/lrclib/lrclib_service.dart';
import 'package:playtier/domain/models/lyrics.dart';
import 'package:playtier/domain/models/playback_state.dart';
import 'package:playtier/domain/models/result.dart';

class MockLrcLib extends Mock implements LrcLibService {}

const songDuration = Duration(minutes: 4);

final state = PlaybackState(
  trackUri: 'spotify:track:t1',
  trackName: 'Uprising',
  artistNames: const ['Muse', 'Guest'],
  albumName: 'The Resistance',
  duration: songDuration,
  position: Duration.zero,
  isPlaying: true,
  updatedAt: DateTime(2026, 1, 1),
);

LrcLibRecord rec({
  String? synced,
  String? plain,
  Duration? duration = songDuration,
}) =>
    (
      syncedLyrics: synced,
      plainLyrics: plain,
      instrumental: false,
      duration: duration,
    );

Lyrics? ok(Result<Lyrics?> result) => switch (result) {
      Ok(:final value) => value,
      Error(:final error) => throw error,
    };

void main() {
  late AppDatabase db;
  late MockLrcLib lrcLib;
  late DateTime now;
  late LyricsRepository repo;

  void whenGet(Future<LrcLibRecord?> Function() answer) {
    when(() => lrcLib.get(
          track: any(named: 'track'),
          artist: any(named: 'artist'),
          album: any(named: 'album'),
          duration: any(named: 'duration'),
        )).thenAnswer((_) => answer());
  }

  void whenSearch(List<LrcLibRecord> results) {
    when(() => lrcLib.search(
          track: any(named: 'track'),
          artist: any(named: 'artist'),
        )).thenAnswer((_) async => results);
  }

  int getCalls() => verify(() => lrcLib.get(
        track: any(named: 'track'),
        artist: any(named: 'artist'),
        album: any(named: 'album'),
        duration: any(named: 'duration'),
      )).callCount;

  setUpAll(() => registerFallbackValue(Duration.zero));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    lrcLib = MockLrcLib();
    now = DateTime(2026, 11, 1);
    repo = LyricsRepository(db: db, lrcLib: lrcLib, clock: () => now);
    whenGet(() async => null);
    whenSearch(const []);
  });
  tearDown(() => db.close());

  test('exact match with synced lyrics: parsed lines', () async {
    whenGet(() async => rec(synced: '[00:01.00]One\n[00:03.00]Two'));

    final lyrics = ok(await repo.get(state));
    expect(lyrics?.isSynced, isTrue);
    expect(lyrics?.lines, const [
      LyricLine(Duration(seconds: 1), 'One'),
      LyricLine(Duration(seconds: 3), 'Two'),
    ]);
    verify(() => lrcLib.get(
          track: 'Uprising',
          artist: 'Muse',
          album: 'The Resistance',
          duration: songDuration,
        )).called(1);
    verifyNever(() => lrcLib.search(
          track: any(named: 'track'),
          artist: any(named: 'artist'),
        ));
  });

  test('only plain lyrics: Lyrics.plain', () async {
    whenGet(() async => rec(plain: '  Line one\nLine two \n'));

    final lyrics = ok(await repo.get(state));
    expect(lyrics, const Lyrics.plain('Line one\nLine two'));
  });

  test('synced text without timed lines falls back to plain', () async {
    whenGet(() async => rec(synced: 'no times here', plain: 'Plain'));
    expect(ok(await repo.get(state)), const Lyrics.plain('Plain'));
  });

  test('no exact match: uses search', () async {
    whenSearch([rec(synced: '[00:02.00]Found')]);

    final lyrics = ok(await repo.get(state));
    expect(lyrics?.lines.single.text, 'Found');
    verify(() => lrcLib.search(track: 'Uprising', artist: 'Muse')).called(1);
  });

  test('cache: second call does not query LRCLIB', () async {
    whenGet(() async => rec(synced: '[00:01.00]One'));

    await repo.get(state);
    final again = ok(await repo.get(state));

    expect(again?.lines.single.text, 'One');
    expect(getCalls(), 1);
  });

  test('cache survives a new repository (stored in the database)', () async {
    whenGet(() async => rec(synced: '[00:01.00]One'));
    await repo.get(state);

    final other = LyricsRepository(db: db, lrcLib: lrcLib, clock: () => now);
    expect(ok(await other.get(state))?.isSynced, isTrue);
    expect(getCalls(), 1);
  });

  test('misses are cached and retried after missTtl', () async {
    expect(ok(await repo.get(state)), isNull);
    expect(ok(await repo.get(state)), isNull);
    expect(getCalls(), 1);

    now = now.add(LyricsRepository.missTtl + const Duration(minutes: 1));
    whenGet(() async => rec(synced: '[00:01.00]Now it has lyrics'));

    expect(ok(await repo.get(state))?.isSynced, isTrue);
    expect(getCalls(), 1); // verify() above reset the count.
  });

  test('hits never expire', () async {
    whenGet(() async => rec(plain: 'Text'));
    await repo.get(state);

    now = now.add(const Duration(days: 365));
    expect(ok(await repo.get(state)), const Lyrics.plain('Text'));
    expect(getCalls(), 1);
  });

  test('errors are returned and not cached', () async {
    whenGet(() async => throw const LrcLibApiException(500, 'down'));
    expect(await repo.get(state), isA<Error<Lyrics?>>());

    whenGet(() async => rec(plain: 'Back'));
    expect(ok(await repo.get(state)), const Lyrics.plain('Back'));
  });

  test('parallel calls share one request', () async {
    final answer = Completer<LrcLibRecord?>();
    whenGet(() => answer.future);

    final first = repo.get(state);
    final second = repo.get(state);
    answer.complete(rec(plain: 'Shared'));

    expect(ok(await first), const Lyrics.plain('Shared'));
    expect(ok(await second), const Lyrics.plain('Shared'));
    expect(getCalls(), 1);
  });

  group('bestMatch', () {
    test('prefers synced lyrics with a close duration', () {
      final plain = rec(plain: 'p');
      final synced = rec(synced: '[00:01.00]s');
      expect(LyricsRepository.bestMatch([plain, synced], songDuration), synced);
    });

    test('plain lyrics when nothing close is synced', () {
      final plain = rec(plain: 'p');
      final farSynced = rec(
        synced: '[00:01.00]s',
        duration: songDuration + const Duration(seconds: 30),
      );
      expect(
        LyricsRepository.bestMatch([farSynced, plain], songDuration),
        plain,
      );
    });

    test('accepts a difference up to maxDurationDiff', () {
      final near = rec(
        synced: '[00:01.00]s',
        duration: songDuration - LyricsRepository.maxDurationDiff,
      );
      expect(LyricsRepository.bestMatch([near], songDuration), near);
    });

    test('skips results without lyrics or without duration', () {
      expect(
        LyricsRepository.bestMatch(
          [rec(), rec(synced: '[00:01.00]s', duration: null)],
          songDuration,
        ),
        isNull,
      );
    });
  });
}