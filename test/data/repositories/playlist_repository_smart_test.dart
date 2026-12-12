import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/local/tables.dart';
import 'package:playtier/data/services/spotify/dto/spotify_playlist_dto.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/engines/smart_rule_codec.dart';
import 'package:playtier/domain/models/filter_criteria.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/smart_rule.dart';

class MockSpotify extends Mock implements SpotifyApiService {}

/// Smart playlists keep their rule (FR-17.1, FR-17.6).
void main() {
  late AppDatabase db;
  late MockSpotify api;
  late PlaylistRepository repo;

  final rule = SmartRule(
    source: SmartRule.artist('a1'),
    criteria: FilterCriteria(levels: {4, 5}, yearFrom: 2010),
  );

  setUpAll(() => registerFallbackValue(<String>[]));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    api = MockSpotify();
    repo = PlaylistRepository(api: api, db: db);
    when(
      () => api.createPlaylist(any(), description: any(named: 'description')),
    ).thenAnswer(
      (_) async => const SpotifyPlaylistDto(
        id: 'new1',
        name: 'good kid',
        ownerId: 'me',
        trackCount: 0,
      ),
    );
    when(() => api.addPlaylistItems(any(), any()))
        .thenAnswer((_) async => null);
  });
  tearDown(() => db.close());

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };

  test('a Permanent with a rule is saved as a smart playlist', () async {
    final before = DateTime.now();
    ok(await repo.createPermanent('good kid', ['spotify:track:1'], rule: rule));

    final smart = ok(await repo.getSmartPlaylists()).single;
    expect(smart.id, 'new1');
    expect(smart.name, 'good kid');
    expect(smart.rule, rule);
    expect(smart.autoUpdate, isTrue);
    // The database keeps whole seconds.
    expect(
      smart.lastEvaluatedAt!.isBefore(
        before.subtract(const Duration(seconds: 1)),
      ),
      isFalse,
    );
  });

  test('"Add new songs automatically" off keeps the rule', () async {
    ok(
      await repo.createPermanent(
        'good kid',
        ['spotify:track:1'],
        rule: rule,
        autoUpdate: false,
      ),
    );

    final smart = ok(await repo.getSmartPlaylists()).single;
    expect(smart.rule, rule);
    expect(smart.autoUpdate, isFalse);
  });

  test('without a rule it is a plain permanent playlist', () async {
    ok(await repo.createPermanent('Plain', ['spotify:track:1']));

    expect(ok(await repo.getSmartPlaylists()), isEmpty);
    final row = await db.select(db.appPlaylists).getSingle();
    expect(row.kind, AppPlaylistKind.permanent);
    expect(row.criteria, isNull);
    expect(row.autoUpdate, isFalse);
  });

  test('the rule is stored as JSON in the criteria column', () async {
    ok(await repo.createPermanent('good kid', ['spotify:track:1'], rule: rule));
    final row = await db.select(db.appPlaylists).getSingle();

    expect(row.criteria, SmartRuleCodec.toText(rule));
    expect(SmartRuleCodec.fromText(row.criteria), rule);
  });

  test('a rule that cannot be read is skipped', () async {
    await db
        .into(db.appPlaylists)
        .insert(
          AppPlaylistsCompanion.insert(
            id: 'broken',
            name: 'Broken',
            kind: AppPlaylistKind.permanent,
            createdAt: DateTime(2026, 12, 1),
            criteria: const Value('{"source": "playlist:x"}'),
          ),
        );

    expect(ok(await repo.getSmartPlaylists()), isEmpty);
  });

  test('imported playlists come in with their rule', () async {
    final added = ok(
      await repo.addPermanentPlaylists(
        [(id: 'p1', name: 'Smart'), (id: 'p2', name: 'Plain')],
        smart: {'p1': (rule: rule, autoUpdate: false)},
      ),
    );

    expect(added, 2);
    final smart = ok(await repo.getSmartPlaylists()).single;
    expect(smart.id, 'p1');
    expect(smart.rule, rule);
    expect(smart.autoUpdate, isFalse);
    expect(smart.lastEvaluatedAt, isNotNull);
  });
}
