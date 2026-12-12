import 'dart:convert';

import '../models/levels_backup.dart';
import '../models/like_level.dart';
import 'smart_rule_codec.dart';

/// Result of reading a levels file: the backup, or why it was refused.
typedef LevelsBackupCheck = ({LevelsBackup? backup, List<String> errors});

/// Writes and reads the levels file (FR-3.5). Pure Dart, no I/O.
///
/// ```json
/// {
///   "app": "PlayTier",
///   "version": 2,
///   "exportedAt": "2026-11-26T11:30:00.000Z",
///   "levels": { "4uLU6hMCjMI75M1A2tKUQC": 5 },
///   "permanentPlaylists": [
///     { "id": "37i9dQZF1DXcBWIGoYBM5M", "name": "Rock + Pop" },
///     {
///       "id": "1a2b3c", "name": "good kid",
///       "smart": { "autoUpdate": true, "rule": { "source": "artist:3TVXt…" } }
///     }
///   ]
/// }
/// ```
///
/// Validation (FR-3.5): `app` must be [app]; `version` must be
/// [oldestVersion]–[version] (version 1 files have no `smart`, FR-17.6);
/// `levels` is required, its values whole numbers 1–5; `exportedAt`,
/// `permanentPlaylists` and `smart` are optional; a `smart` needs a valid
/// rule (`SmartRuleCodec`). Unknown keys are ignored.
abstract final class LevelsBackupCodec {
  static const app = 'PlayTier';
  static const version = 2;

  /// Files from v1.0–v1.2 (no smart playlists) are still imported.
  static const oldestVersion = 1;

  /// Invalid entries named in an error before "and N more".
  static const maxExamples = 3;

  /// The file text: pretty-printed, levels sorted by track id (stable
  /// diffs), only levels 2–5.
  static String encode(LevelsBackup backup) {
    final ids = [
      for (final MapEntry(:key, :value) in backup.levels.entries)
        if (value.isLiked) key,
    ]..sort();
    final json = {
      'app': app,
      'version': version,
      if (backup.exportedAt case final date?)
        'exportedAt': date.toUtc().toIso8601String(),
      'levels': {for (final id in ids) id: backup.levels[id]!.value},
      'permanentPlaylists': [
        for (final p in backup.permanentPlaylists)
          {
            'id': p.id,
            'name': p.name,
            if (backup.smartPlaylists[p.id] case final smart?)
              'smart': {
                'autoUpdate': smart.autoUpdate,
                'rule': SmartRuleCodec.encode(smart.rule),
              },
          },
      ],
    };
    return '${const JsonEncoder.withIndent('  ').convert(json)}\n';
  }

  /// Reads and validates [text]. Returns the backup, or every problem
  /// found (English, for the UI).
  static LevelsBackupCheck decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return _refused(['The file is not valid JSON.']);
    }
    if (json is! Map<String, dynamic>) {
      return _refused(['The file is not a levels file.']);
    }
    if (json['app'] != app) {
      return _refused(['This is not a PlayTier levels file.']);
    }

    final errors = <String>[];
    _checkVersion(json['version'], errors);
    final exportedAt = _date(json['exportedAt'], errors);
    final levels = _levels(json['levels'], errors);
    final (playlists, smart) = _playlists(json['permanentPlaylists'], errors);

    if (errors.isNotEmpty) return _refused(errors);
    return (
      backup: LevelsBackup(
        exportedAt: exportedAt,
        levels: levels,
        permanentPlaylists: playlists,
        smartPlaylists: smart,
      ),
      errors: const <String>[],
    );
  }

  static LevelsBackupCheck _refused(List<String> errors) =>
      (backup: null, errors: errors);

  static void _checkVersion(Object? value, List<String> errors) {
    if (value == null) {
      errors.add('"version" is required.');
    } else if (value is int && value > version) {
      errors.add(
        'The file was made by a newer PlayTier (version $value). '
        'Update the app.',
      );
    } else if (value is! int || value < oldestVersion) {
      errors.add('Unsupported version: $value (expected $version).');
    }
  }

  static DateTime? _date(Object? value, List<String> errors) {
    if (value == null) return null;
    final date = value is String ? DateTime.tryParse(value) : null;
    if (date == null) {
      errors.add('"exportedAt" is not a valid date.');
      return null;
    }
    return date.toUtc();
  }

  static Map<String, LikeLevel> _levels(Object? value, List<String> errors) {
    if (value == null) {
      errors.add('"levels" is required.');
      return const {};
    }
    if (value is! Map<String, dynamic>) {
      errors.add('"levels" must be an object of track id → level.');
      return const {};
    }

    final levels = <String, LikeLevel>{};
    final invalid = <String>[];
    for (final MapEntry(:key, value: level) in value.entries) {
      if (key.trim().isNotEmpty &&
          level is int &&
          level >= LikeLevel.min &&
          level <= LikeLevel.max) {
        levels[key] = LikeLevel(level);
      } else {
        invalid.add('"$key": ${jsonEncode(level)}');
      }
    }
    if (invalid.isNotEmpty) {
      errors.add(
        '${_count(invalid.length, 'level')} not valid '
        '(whole numbers ${LikeLevel.min}–${LikeLevel.max}): '
        '${_examples(invalid)}.',
      );
    }
    return levels;
  }

  static (List<BackupPlaylist>, Map<String, BackupSmart>) _playlists(
    Object? value,
    List<String> errors,
  ) {
    if (value == null) return (const [], const {});
    if (value is! List) {
      errors.add('"permanentPlaylists" must be a list.');
      return (const [], const {});
    }

    final playlists = <BackupPlaylist>[];
    final smart = <String, BackupSmart>{};
    final seen = <String>{};
    var invalid = 0;
    var invalidSmart = 0;
    for (final item in value) {
      final id = item is Map<String, dynamic> ? item['id'] : null;
      final name = item is Map<String, dynamic> ? item['name'] : null;
      if (id is! String ||
          id.trim().isEmpty ||
          name is! String ||
          name.trim().isEmpty) {
        invalid++;
        continue;
      }
      if (!seen.add(id)) continue;
      playlists.add((id: id, name: name.trim()));

      final rawSmart = (item as Map<String, dynamic>)['smart'];
      if (rawSmart == null) continue;
      final rule = rawSmart is Map<String, dynamic>
          ? SmartRuleCodec.decode(rawSmart['rule'])
          : null;
      final autoUpdate = rawSmart is Map<String, dynamic>
          ? rawSmart['autoUpdate'] ?? true
          : null;
      if (rule == null || autoUpdate is! bool) {
        invalidSmart++;
        continue;
      }
      smart[id] = (rule: rule, autoUpdate: autoUpdate);
    }
    if (invalid > 0) {
      errors.add(
        '${_count(invalid, 'permanent playlist')} without a valid '
        '"id" and "name".',
      );
    }
    if (invalidSmart > 0) {
      errors.add(
        '${_count(invalidSmart, 'smart playlist')} without a valid '
        '"rule".',
      );
    }
    return (playlists, smart);
  }

  /// "1 level is" / "3 levels are".
  static String _count(int n, String noun) =>
      n == 1 ? '1 $noun is' : '$n ${noun}s are';

  static String _examples(List<String> items) {
    final shown = items.take(maxExamples).join(', ');
    final more = items.length - maxExamples;
    return more > 0 ? '$shown and $more more' : shown;
  }
}
