import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/library_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/repositories/smart_playlist_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/local/tables.dart';
import 'package:playtier/domain/models/filter_criteria.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/smart_rule.dart';
import 'package:playtier/domain/models/track.dart';

class MockLibrary extends Mock implements LibraryRepository {}

class MockLevels extends Mock implements LevelsRepository {}

class MockPlaylists extends Mock implements PlaylistRepository {}

final checked = DateTime.utc(2026, 12, 10, 12);

Track song(String id, String artist, {int hoursAfter = 1}) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
  artistIds: [artist],
  albumId: 'al',
  albumName: 'Album',
  duration: const Duration(minutes: 3),
  addedAt: checked.add(Duration(hours: hoursAfter)),
);

void main() {
  late AppDatabase db;
  late MockLibrary library;
  late MockLevels levels;
  late MockPlaylists playlists;
  late SmartPlaylistRepository repo;
  late List<Track> tracks;

  final goodKid = (
    id: 'gk',
    name: 'good kid',
    rule: SmartRule(
      source: SmartRule.artist('kendrick'),
      criteria: FilterCriteria.empty,
    ),
    autoUpdate: true,
    lastEvaluatedAt: checked,
  );

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    library = MockLibrary();
    levels = MockLevels();
    playlists = MockPlaylists();
    tracks = [
      song('k1', 'kendrick'),
      song('x', 'someone'),
      song('k2', 'kendrick', hoursAfter: 2),
    ];
    when(() => library.watchTracks()).thenAnswer((_) => Stream.value(tracks));
    when(
      () => library.watchArtistGenres(),
    ).thenAnswer((_) => Stream.value(const {}));
    when(() => levels.watchLevels()).thenAnswer((_) => Stream.value(const {}));
    when(
      () => playlists.getSmartPlaylists(),
    ).thenAnswer((_) async => Result.ok([goodKid]));
    when(
      () => playlists.addTracks(any(), any()),
    ).thenAnswer((_) async => const Result.ok(null));
    await db
        .into(db.appPlaylists)
        .insert(
          AppPlaylistsCompanion.insert(
            id: 'gk',
            name: 'good kid',
            kind: AppPlaylistKind.permanent,
            createdAt: checked,
            autoUpdate: const Value(true),
            lastEvaluatedAt: Value(checked),
          ),
        );
    repo = SmartPlaylistRepository(
      db: db,
      library: library,
      levels: levels,
      playlists: playlists,
      settle: Duration.zero,
    );
  });
  tearDown(() async {
    await repo.dispose();
    await db.close();
  });

  Future<DateTime?> lastEvaluated() async =>
      (await db.select(db.appPlaylists).getSingle()).lastEvaluatedAt;

  test('adds the new matching songs in one request and tells it', () async {
    final notices = <SmartAddition>[];
    repo.additions.listen(notices.add);

    await repo.checkAll();
    await pumpEventQueue();

    verify(
      () => playlists.addTracks('gk', ['spotify:track:k1', 'spotify:track:k2']),
    ).called(1);
    expect(notices, [(playlistId: 'gk', name: 'good kid', count: 2)]);
    expect(
      (await lastEvaluated())!.toUtc(),
      checked.add(const Duration(hours: 2)),
    );
  });

  test('a failed add is tried again next time', () async {
    when(
      () => playlists.addTracks(any(), any()),
    ).thenAnswer((_) async => Result.error(Exception('offline')));

    await repo.checkAll();

    expect((await lastEvaluated())!.toUtc(), checked);
  });

  test('playlists with "add automatically" off are left alone', () async {
    when(() => playlists.getSmartPlaylists()).thenAnswer(
      (_) async => Result.ok([
        (
          id: goodKid.id,
          name: goodKid.name,
          rule: goodKid.rule,
          autoUpdate: false,
          lastEvaluatedAt: goodKid.lastEvaluatedAt,
        ),
      ]),
    );

    await repo.checkAll();

    verifyNever(() => playlists.addTracks(any(), any()));
    verifyNever(() => library.watchTracks());
  });

  test('logged out: nothing is checked', () async {
    final loggedIn = ValueNotifier(false);
    addTearDown(loggedIn.dispose);
    final loggedOut = SmartPlaylistRepository(
      db: db,
      library: library,
      levels: levels,
      playlists: playlists,
      loggedIn: loggedIn,
      settle: Duration.zero,
    );
    addTearDown(loggedOut.dispose);

    await loggedOut.checkAll();

    verifyNever(() => playlists.getSmartPlaylists());
  });

  test('a change of the library starts a check', () async {
    repo.start();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    clearInteractions(playlists);
    tracks = [...tracks, song('k3', 'kendrick', hoursAfter: 3)];

    await db
        .into(db.artists)
        .insert(ArtistsCompanion.insert(id: 'kendrick', name: 'Kendrick'));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    verify(() => playlists.getSmartPlaylists()).called(greaterThan(0));
  });
}
