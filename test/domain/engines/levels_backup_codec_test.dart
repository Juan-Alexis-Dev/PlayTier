import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/levels_backup_codec.dart';
import 'package:playtier/domain/models/filter_criteria.dart';
import 'package:playtier/domain/models/levels_backup.dart';
import 'package:playtier/domain/models/like_level.dart';
import 'package:playtier/domain/models/smart_rule.dart';

/// A levels file as text; pass null to leave a key out.
String file({
  Object? app = 'PlayTier',
  Object? version = 1,
  Object? exportedAt = '2026-11-26T11:30:00Z',
  Object? levels = const {'track5': 5, 'track3': 3},
  Object? permanentPlaylists = const [
    {'id': 'p1', 'name': 'Rock + Pop'},
  ],
}) => jsonEncode({
  'app': ?app,
  'version': ?version,
  'exportedAt': ?exportedAt,
  'levels': ?levels,
  'permanentPlaylists': ?permanentPlaylists,
});

List<String> errorsOf(String text) => LevelsBackupCodec.decode(text).errors;

void main() {
  group('decode', () {
    test('valid file', () {
      final check = LevelsBackupCodec.decode(file());

      expect(check.errors, isEmpty);
      expect(
        check.backup,
        LevelsBackup(
          exportedAt: DateTime.utc(2026, 11, 26, 11, 30),
          levels: {'track5': LikeLevel(5), 'track3': LikeLevel(3)},
          permanentPlaylists: const [(id: 'p1', name: 'Rock + Pop')],
        ),
      );
    });

    test('the example of requirements.md is valid', () {
      const example = '''
{
  "app": "PlayTier",
  "version": 1,
  "exportedAt": "2026-11-26T11:30:00Z",
  "levels": { "4uLU6hMCjMI75M1A2tKUQC": 5, "7GhIk7Il098yCjg4BQjzvb": 3 },
  "permanentPlaylists": [{ "id": "37i9dQZF1DXcBWIGoYBM5M", "name": "Rock + Pop" }]
}''';
      final backup = LevelsBackupCodec.decode(example).backup;
      expect(backup?.levels.length, 2);
      expect(backup?.permanentPlaylists.single.name, 'Rock + Pop');
    });

    test('exportedAt and permanentPlaylists are optional', () {
      final backup = LevelsBackupCodec.decode(
        file(exportedAt: null, permanentPlaylists: null),
      ).backup;
      expect(backup?.exportedAt, isNull);
      expect(backup?.permanentPlaylists, isEmpty);
    });

    test('empty levels is valid (everything back to level 1)', () {
      expect(
        LevelsBackupCodec.decode(file(levels: {})).backup?.levels,
        isEmpty,
      );
    });

    test('level 1 is accepted', () {
      expect(LevelsBackupCodec.decode(file(levels: {'t': 1})).backup?.levels, {
        't': LikeLevel(1),
      });
    });

    test('a date with an offset becomes UTC', () {
      final backup = LevelsBackupCodec.decode(
        file(exportedAt: '2026-11-26T05:30:00-06:00'),
      ).backup;
      expect(backup?.exportedAt, DateTime.utc(2026, 11, 26, 11, 30));
      expect(backup?.exportedAt?.isUtc, isTrue);
    });

    test('ignores unknown keys', () {
      final text = jsonEncode({
        ...jsonDecode(file()) as Map<String, dynamic>,
        'device': 'Honor',
      });
      expect(errorsOf(text), isEmpty);
    });

    test('version 1 files are still read, without smart playlists', () {
      final backup = LevelsBackupCodec.decode(file(version: 1)).backup;
      expect(backup?.permanentPlaylists.single.id, 'p1');
      expect(backup?.smartPlaylists, isEmpty);
    });

    test('version 2: smart playlists come with their rule (FR-17.6)', () {
      final backup = LevelsBackupCodec.decode(
        file(
          version: 2,
          permanentPlaylists: [
            {'id': 'p1', 'name': 'Plain'},
            {
              'id': 'p2',
              'name': 'good kid',
              'smart': {
                'autoUpdate': false,
                'rule': {
                  'source': 'artist:a1',
                  'levels': [4, 5],
                },
              },
            },
          ],
        ),
      ).backup;

      expect(backup?.permanentPlaylists.length, 2);
      expect(backup?.smartPlaylists.keys, ['p2']);
      final smart = backup!.smartPlaylists['p2']!;
      expect(smart.autoUpdate, isFalse);
      expect(
        smart.rule,
        SmartRule(
          source: 'artist:a1',
          criteria: FilterCriteria(levels: {4, 5}),
        ),
      );
    });

    test('a smart playlist without a valid rule refuses the file', () {
      expect(
        errorsOf(
          file(
            version: 2,
            permanentPlaylists: [
              {
                'id': 'p1',
                'name': 'Odd',
                'smart': {
                  'rule': {'source': 'playlist:x'},
                },
              },
            ],
          ),
        ),
        ['1 smart playlist is without a valid "rule".'],
      );
    });

    test('not JSON', () {
      expect(errorsOf('{oops'), ['The file is not valid JSON.']);
    });

    test('not an object', () {
      expect(errorsOf('[1, 2]'), ['The file is not a levels file.']);
    });

    test('another app (or a palette file) stops at once', () {
      expect(errorsOf(file(app: 'Other')), [
        'This is not a PlayTier levels file.',
      ]);
      expect(errorsOf('{"name": "Night", "seed": "#12C66B"}'), [
        'This is not a PlayTier levels file.',
      ]);
    });

    test('version: missing, newer and unsupported', () {
      expect(errorsOf(file(version: null)), ['"version" is required.']);
      expect(errorsOf(file(version: 3)).single, contains('newer PlayTier'));
      expect(
        errorsOf(file(version: '1')).single,
        startsWith('Unsupported version'),
      );
      expect(
        errorsOf(file(version: 0)).single,
        startsWith('Unsupported version'),
      );
    });

    test('levels missing or not an object', () {
      expect(errorsOf(file(levels: null)), ['"levels" is required.']);
      expect(
        errorsOf(file(levels: [5, 3])).single,
        startsWith('"levels" must be an object'),
      );
    });

    test('invalid levels are listed', () {
      final errors = errorsOf(
        file(levels: {'ok': 4, 'zero': 0, 'six': 6, 'half': 2.5, 'text': '3'}),
      );
      expect(errors, hasLength(1));
      expect(errors.single, startsWith('4 levels are not valid'));
      expect(errors.single, contains('"zero": 0'));
      expect(errors.single, contains('and 1 more'));
    });

    test('one invalid level uses the singular', () {
      expect(
        errorsOf(file(levels: {'x': 9})).single,
        startsWith('1 level is not valid'),
      );
    });

    test('invalid date', () {
      expect(errorsOf(file(exportedAt: 'yesterday')), [
        '"exportedAt" is not a valid date.',
      ]);
    });

    test('permanent playlists: invalid items, not a list, duplicates', () {
      expect(
        errorsOf(
          file(
            permanentPlaylists: [
              {'id': 'p1', 'name': 'A'},
              {'id': '', 'name': 'B'},
              {'name': 'C'},
              'p4',
            ],
          ),
        ).single,
        startsWith('3 permanent playlists are without'),
      );
      expect(errorsOf(file(permanentPlaylists: {'id': 'p1'})), [
        '"permanentPlaylists" must be a list.',
      ]);

      final backup = LevelsBackupCodec.decode(
        file(
          permanentPlaylists: [
            {'id': 'p1', 'name': ' A '},
            {'id': 'p1', 'name': 'A again'},
          ],
        ),
      ).backup;
      expect(backup?.permanentPlaylists, [(id: 'p1', name: 'A')]);
    });

    test('reports every problem at once', () {
      expect(
        errorsOf(file(version: null, exportedAt: 5, levels: {'x': 7})),
        hasLength(3),
      );
    });
  });

  group('encode', () {
    final backup = LevelsBackup(
      exportedAt: DateTime.utc(2026, 11, 26, 11, 30),
      levels: {'b': LikeLevel(3), 'a': LikeLevel(5), 'c': LikeLevel(1)},
      permanentPlaylists: const [(id: 'p1', name: 'Rock + Pop')],
    );

    test('writes the file format, sorted, only levels 2–5', () {
      final json =
          jsonDecode(LevelsBackupCodec.encode(backup)) as Map<String, dynamic>;

      expect(json, {
        'app': 'PlayTier',
        'version': 2,
        'exportedAt': '2026-11-26T11:30:00.000Z',
        'levels': {'a': 5, 'b': 3},
        'permanentPlaylists': [
          {'id': 'p1', 'name': 'Rock + Pop'},
        ],
      });
      expect((json['levels'] as Map).keys, ['a', 'b']);
    });

    test('round-trips through decode', () {
      final decoded = LevelsBackupCodec.decode(LevelsBackupCodec.encode(backup))
          .backup;
      expect(
        decoded,
        backup.copyWith(levels: {'a': LikeLevel(5), 'b': LikeLevel(3)}),
      );
    });

    test('smart playlists round-trip', () {
      final smart = backup.copyWith(
        levels: {'a': LikeLevel(5)},
        smartPlaylists: {
          'p1': (
            rule: SmartRule(
              source: SmartRule.genre('rock'),
              criteria: FilterCriteria(
                genres: {'indie rock'},
                addedFrom: DateTime(2026, 1, 1),
              ),
            ),
            autoUpdate: true,
          ),
        },
      );
      expect(
        LevelsBackupCodec.decode(LevelsBackupCodec.encode(smart)).backup,
        smart,
      );
    });

    test('local dates are written in UTC', () {
      final local = LevelsBackup(exportedAt: DateTime(2026, 11, 26, 5, 30));
      final json =
          jsonDecode(LevelsBackupCodec.encode(local)) as Map<String, dynamic>;
      expect((json['exportedAt'] as String).endsWith('Z'), isTrue);
    });

    test('pretty-printed with a final newline', () {
      final text = LevelsBackupCodec.encode(const LevelsBackup());
      expect(text, contains('\n  "app": "PlayTier"'));
      expect(text.endsWith('}\n'), isTrue);
    });
  });
}
