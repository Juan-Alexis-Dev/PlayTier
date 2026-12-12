import 'like_level.dart';
import 'smart_rule.dart';

/// A permanent playlist created with the app, as stored in a levels file.
typedef BackupPlaylist = ({String id, String name});

/// What makes a permanent playlist smart (FR-17): its rule and whether it
/// adds new songs automatically.
typedef BackupSmart = ({SmartRule rule, bool autoUpdate});

/// Content of a levels file (FR-3.5): like levels by Spotify track id and
/// the app's permanent playlists, to copy them to another device.
///
/// Immutable. On export [levels] holds only tracks at level 2–5; a file
/// may still contain level 1 (valid, it means "back to default").
class LevelsBackup {
  const LevelsBackup({
    this.exportedAt,
    this.levels = const {},
    this.permanentPlaylists = const [],
    this.smartPlaylists = const {},
  });

  /// When the file was made (UTC); null if the file has no date.
  final DateTime? exportedAt;

  /// Track id → level.
  final Map<String, LikeLevel> levels;

  /// Permanent playlists, without duplicates.
  final List<BackupPlaylist> permanentPlaylists;

  /// Playlist id → rule, for the [permanentPlaylists] that are smart
  /// (FR-17.6). Version 1 files have none.
  final Map<String, BackupSmart> smartPlaylists;

  LevelsBackup copyWith({
    DateTime? exportedAt,
    Map<String, LikeLevel>? levels,
    List<BackupPlaylist>? permanentPlaylists,
    Map<String, BackupSmart>? smartPlaylists,
  }) {
    return LevelsBackup(
      exportedAt: exportedAt ?? this.exportedAt,
      levels: levels ?? this.levels,
      permanentPlaylists: permanentPlaylists ?? this.permanentPlaylists,
      smartPlaylists: smartPlaylists ?? this.smartPlaylists,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LevelsBackup &&
          other.exportedAt == exportedAt &&
          _mapEquals(other.levels, levels) &&
          _listEquals(other.permanentPlaylists, permanentPlaylists) &&
          _smartEquals(other.smartPlaylists, smartPlaylists);

  @override
  int get hashCode => Object.hash(
    exportedAt,
    Object.hashAllUnordered(
      levels.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    Object.hashAll(permanentPlaylists),
    Object.hashAllUnordered(
      smartPlaylists.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  @override
  String toString() =>
      'LevelsBackup(${levels.length} levels, '
      '${permanentPlaylists.length} playlists '
      '(${smartPlaylists.length} smart), exportedAt: $exportedAt)';
}

bool _mapEquals(Map<String, LikeLevel> a, Map<String, LikeLevel> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}

bool _smartEquals(Map<String, BackupSmart> a, Map<String, BackupSmart> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}

bool _listEquals(List<BackupPlaylist> a, List<BackupPlaylist> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
