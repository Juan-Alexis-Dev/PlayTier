import 'like_level.dart';

/// A permanent playlist created with the app, as stored in a levels file.
typedef BackupPlaylist = ({String id, String name});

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
  });

  /// When the file was made (UTC); null if the file has no date.
  final DateTime? exportedAt;

  /// Track id → level.
  final Map<String, LikeLevel> levels;

  /// Permanent playlists, without duplicates.
  final List<BackupPlaylist> permanentPlaylists;

  LevelsBackup copyWith({
    DateTime? exportedAt,
    Map<String, LikeLevel>? levels,
    List<BackupPlaylist>? permanentPlaylists,
  }) {
    return LevelsBackup(
      exportedAt: exportedAt ?? this.exportedAt,
      levels: levels ?? this.levels,
      permanentPlaylists: permanentPlaylists ?? this.permanentPlaylists,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LevelsBackup &&
          other.exportedAt == exportedAt &&
          _mapEquals(other.levels, levels) &&
          _listEquals(other.permanentPlaylists, permanentPlaylists);

  @override
  int get hashCode => Object.hash(
        exportedAt,
        Object.hashAllUnordered(
          levels.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        Object.hashAll(permanentPlaylists),
      );

  @override
  String toString() => 'LevelsBackup(${levels.length} levels, '
      '${permanentPlaylists.length} playlists, exportedAt: $exportedAt)';
}

bool _mapEquals(Map<String, LikeLevel> a, Map<String, LikeLevel> b) {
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