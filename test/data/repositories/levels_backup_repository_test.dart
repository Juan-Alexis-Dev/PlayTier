import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/levels_backup_repository.dart';
import 'package:playtier/data/repositories/levels_file_exception.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/playlist_repository.dart';
import 'package:playtier/data/services/local/file_service.dart';
import 'package:playtier/domain/models/filter_criteria.dart';
import 'package:playtier/domain/models/levels_backup.dart';
import 'package:playtier/domain/models/like_level.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/domain/models/smart_rule.dart';

class MockLevels extends Mock implements LevelsRepository {}

class MockPlaylists extends Mock implements PlaylistRepository {}

class MockFiles extends Mock implements FileService {}

final now = DateTime(2026, 11, 30, 23, 10);

String levelsFile({
  Map<String, int> levels = const {'a': 5, 'gone': 3},
  List<Map<String, String>> playlists = const [
    {'id': 'known', 'name': 'Known'},
    {'id': 'alive', 'name': 'Alive'},
    {'id': 'deleted', 'name': 'Deleted'},
  ],
}) => jsonEncode({
  'app': 'PlayTier',
  'version': 1,
  'levels': levels,
  'permanentPlaylists': playlists,
});

void main() {
  late MockLevels levels;
  late MockPlaylists playlists;
  late MockFiles files;
  late LevelsBackupRepository repo;

  setUpAll(() {
    registerFallbackValue(<String>[]);
    registerFallbackValue(<String, LikeLevel>{});
    registerFallbackValue(<BackupPlaylist>[]);
    registerFallbackValue(<String, BackupSmart>{});
  });

  setUp(() {
    levels = MockLevels();
    playlists = MockPlaylists();
    files = MockFiles();
    repo = LevelsBackupRepository(
      levels: levels,
      playlists: playlists,
      files: files,
      clock: () => now,
    );

    when(() => levels.getLikedLevels())
        .thenAnswer((_) async => Result.ok({'a': LikeLevel(4)}));
    when(() => levels.countInMain(any()))
        .thenAnswer((_) async => const Result.ok((inMain: 1, skipped: 1)));
    when(
      () => playlists.getPermanentPlaylists(),
    ).thenAnswer((_) async => const Result.ok([(id: 'known', name: 'Known')]));
    when(() => playlists.findInLibrary(any())).thenAnswer(
      (_) async => const Result.ok([(id: 'alive', name: 'Alive now')]),
    );
    when(
      () => playlists.getSmartPlaylists(),
    ).thenAnswer((_) async => const Result.ok(<SmartPlaylist>[]));
  });

  void pick(String? text) {
    when(() => files.pickJson(title: any(named: 'title'))).thenAnswer(
      (_) async => text == null ? null : (name: 'l.json', text: text),
    );
  }

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };

  group('exportToFile', () {
    test('writes levels and permanent playlists with a dated name', () async {
      Map<Symbol, dynamic>? args;
      when(
        () => files.saveJson(
          fileName: any(named: 'fileName'),
          json: any(named: 'json'),
          title: any(named: 'title'),
        ),
      ).thenAnswer((invocation) async {
        args = invocation.namedArguments;
        return '/home/me/l.json';
      });

      expect(ok(await repo.exportToFile()), '/home/me/l.json');
      expect(args?[#fileName], 'playtier-levels-2026-11-30');
      final json = jsonDecode(args?[#json] as String) as Map<String, dynamic>;
      expect(json['app'], 'PlayTier');
      expect(json['levels'], {'a': 4});
      expect(json['permanentPlaylists'], [
        {'id': 'known', 'name': 'Known'},
      ]);
      expect(json['exportedAt'], now.toUtc().toIso8601String());
    });

    test('smart playlists travel with their rule (FR-17.6)', () async {
      final rule = SmartRule(
        source: SmartRule.artist('a1'),
        criteria: FilterCriteria(levels: {5}),
      );
      when(() => playlists.getSmartPlaylists()).thenAnswer(
        (_) async => Result.ok([
          (
            id: 'known',
            name: 'Known',
            rule: rule,
            autoUpdate: false,
            lastEvaluatedAt: now,
          ),
        ]),
      );
      String? json;
      when(
        () => files.saveJson(
          fileName: any(named: 'fileName'),
          json: any(named: 'json'),
          title: any(named: 'title'),
        ),
      ).thenAnswer((invocation) async {
        json = invocation.namedArguments[#json] as String;
        return '/home/me/l.json';
      });

      await repo.exportToFile();

      final file = jsonDecode(json!) as Map<String, dynamic>;
      expect(file['version'], 2);
      expect(file['permanentPlaylists'], [
        {
          'id': 'known',
          'name': 'Known',
          'smart': {
            'autoUpdate': false,
            'rule': {
              'source': 'artist:a1',
              'levels': [5],
            },
          },
        },
      ]);
    });

    test('a database error is returned and nothing is saved', () async {
      when(() => levels.getLikedLevels())
          .thenAnswer((_) async => Result.error(Exception('db')));

      expect(await repo.exportToFile(), isA<Error<String?>>());
      verifyNever(
        () => files.saveJson(
          fileName: any(named: 'fileName'),
          json: any(named: 'json'),
          title: any(named: 'title'),
        ),
      );
    });
  });

  group('pickImport', () {
    test('cancelled: Ok(null)', () async {
      pick(null);
      expect(ok(await repo.pickImport()), isNull);
    });

    test('invalid file: LevelsFileException with the codec errors', () async {
      pick('{"app": "Other"}');
      final result = await repo.pickImport();
      expect(
        (result as Error).error,
        isA<LevelsFileException>().having((e) => e.errors, 'errors', [
          'This is not a PlayTier levels file.',
        ]),
      );
    });

    test(
      'summary: tracks in/out of main, playlists new/known/missing',
      () async {
        pick(levelsFile());

        final preview = ok(await repo.pickImport())!;

        expect(preview.tracksWithLevel, 1);
        expect(preview.skippedTracks, 1);
        expect(preview.playlistsAlreadyKnown, 1);
        expect(preview.playlistsToAdd, [(id: 'alive', name: 'Alive now')]);
        expect(preview.playlistsMissing, 1);
        expect(preview.playlistsChecked, isTrue);
        verify(
          () => levels.countInMain(any(that: unorderedEquals(['a', 'gone']))),
        ).called(1);
        // Only playlists the app does not know are checked in Spotify.
        verify(
          () => playlists.findInLibrary([
            (id: 'alive', name: 'Alive'),
            (id: 'deleted', name: 'Deleted'),
          ]),
        ).called(1);
      },
    );

    test('offline: levels still import, playlists unchecked', () async {
      pick(levelsFile());
      when(() => playlists.findInLibrary(any()))
          .thenAnswer((_) async => Result.error(Exception('offline')));

      final preview = ok(await repo.pickImport())!;

      expect(preview.playlistsChecked, isFalse);
      expect(preview.playlistsToAdd, isEmpty);
      expect(preview.playlistsMissing, 0);
      expect(preview.tracksWithLevel, 1);
    });
  });

  group('applyImport', () {
    late LevelsImportPreview preview;

    setUp(() async {
      pick(levelsFile());
      preview = ok(await repo.pickImport())!;
      when(() => levels.replaceLevels(any()))
          .thenAnswer((_) async => const Result.ok(1));
      when(
        () => playlists.addPermanentPlaylists(
          any(),
          smart: any(named: 'smart'),
        ),
      ).thenAnswer((_) async => const Result.ok(1));
    });

    test('replaces the levels and adds the playlists', () async {
      expect(ok(await repo.applyImport(preview)), 1);

      verify(
        () => levels.replaceLevels({'a': LikeLevel(5), 'gone': LikeLevel(3)}),
      ).called(1);
      verify(
        () => playlists.addPermanentPlaylists([
          (id: 'alive', name: 'Alive now'),
        ], smart: const {}),
      ).called(1);
    });

    test('rules of the file go with the playlists they belong to', () async {
      pick(
        jsonEncode({
          'app': 'PlayTier',
          'version': 2,
          'levels': {'a': 5},
          'permanentPlaylists': [
            {
              'id': 'alive',
              'name': 'Alive',
              'smart': {
                'autoUpdate': true,
                'rule': {'source': 'liked'},
              },
            },
          ],
        }),
      );
      final smartPreview = ok(await repo.pickImport())!;

      await repo.applyImport(smartPreview);

      verify(
        () => playlists.addPermanentPlaylists(
          [(id: 'alive', name: 'Alive now')],
          smart: {
            'alive': (
              rule: SmartRule(
                source: SmartRule.liked,
                criteria: FilterCriteria.empty,
              ),
              autoUpdate: true,
            ),
          },
        ),
      ).called(1);
    });

    test('if levels fail, playlists are not touched', () async {
      when(() => levels.replaceLevels(any()))
          .thenAnswer((_) async => Result.error(Exception('db')));

      expect(await repo.applyImport(preview), isA<Error<int>>());
      verifyNever(
        () => playlists.addPermanentPlaylists(
          any(),
          smart: any(named: 'smart'),
        ),
      );
    });
  });

  test('fileNameFor pads month and day', () {
    expect(
      LevelsBackupRepository.fileNameFor(DateTime(2027, 3, 5)),
      'playtier-levels-2027-03-05',
    );
  });
}
