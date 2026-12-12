import '../../domain/engines/levels_backup_codec.dart';
import '../../domain/models/levels_backup.dart';
import '../../domain/models/result.dart';
import '../services/local/file_service.dart';
import 'levels_file_exception.dart';
import 'levels_repository.dart';
import 'playlist_repository.dart';
import '../../l10n/app_text.dart';

/// What an import will do, shown before applying it (FR-3.5).
typedef LevelsImportPreview = ({
  LevelsBackup backup,

  /// Tracks of the file that are in the main playlist (get their level).
  int tracksWithLevel,

  /// Tracks of the file not in the main playlist (skipped).
  int skippedTracks,

  /// Permanent playlists of the file that still exist in Spotify and the
  /// app does not know yet (added to Home).
  List<BackupPlaylist> playlistsToAdd,

  /// Permanent playlists of the file the app already has.
  int playlistsAlreadyKnown,

  /// Permanent playlists of the file that no longer exist in Spotify.
  int playlistsMissing,

  /// False when Spotify could not be reached: only levels are imported.
  bool playlistsChecked,
});

/// Export and import of the levels file (FR-3.5): like levels 2–5 and the
/// app's permanent playlists with the rules of smart ones (FR-17.6), to
/// copy them between devices.
///
/// Import is two steps so the UI can show a summary first:
/// [pickImport] reads, validates and previews; [applyImport] replaces the
/// levels and adds the playlists.
class LevelsBackupRepository {
  LevelsBackupRepository({
    required this._levels,
    required this._playlists,
    required this._files,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LevelsRepository _levels;
  final PlaylistRepository _playlists;
  final FileService _files;
  final DateTime Function() _clock;

  /// Saves the levels file. Ok(where it was saved), Ok(null) when cancelled.
  Future<Result<String?>> exportToFile() async {
    try {
      final levels = _value(await _levels.getLikedLevels());
      final playlists = _value(await _playlists.getPermanentPlaylists());
      final smart = _value(await _playlists.getSmartPlaylists());
      final now = _clock();
      final text = LevelsBackupCodec.encode(
        LevelsBackup(
          exportedAt: now,
          levels: levels,
          permanentPlaylists: playlists,
          smartPlaylists: {
            for (final p in smart)
              p.id: (rule: p.rule, autoUpdate: p.autoUpdate),
          },
        ),
      );
      final saved = await _files.saveJson(
        title: AppText.current.levelsExport,
        fileName: fileNameFor(now),
        json: text,
      );
      return Result.ok(saved);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Asks for a levels file and previews the import. Ok(null) when
  /// cancelled; [LevelsFileException] when the file is refused.
  Future<Result<LevelsImportPreview?>> pickImport() async {
    try {
      final file = await _files.pickJson(title: AppText.current.levelsImport);
      if (file == null) return const Result.ok(null);

      final check = LevelsBackupCodec.decode(file.text);
      final backup = check.backup;
      if (backup == null) {
        return Result.error(LevelsFileException(check.errors));
      }

      final counts = _value(await _levels.countInMain(backup.levels.keys));
      final known = {
        for (final p in _value(await _playlists.getPermanentPlaylists())) p.id,
      };
      final fromFile = backup.permanentPlaylists;
      final unknown = [
        for (final p in fromFile)
          if (!known.contains(p.id)) p,
      ];

      // Spotify is only needed for the playlists: offline, levels still go.
      final found = await _playlists.findInLibrary(unknown);
      final checked = found is Ok<List<BackupPlaylist>>;
      final toAdd = switch (found) {
        Ok(:final value) => value,
        Error() => const <BackupPlaylist>[],
      };

      return Result.ok((
        backup: backup,
        tracksWithLevel: counts.inMain,
        skippedTracks: counts.skipped,
        playlistsToAdd: toAdd,
        playlistsAlreadyKnown: fromFile.length - unknown.length,
        playlistsMissing: checked ? unknown.length - toAdd.length : 0,
        playlistsChecked: checked,
      ));
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Applies [preview]: replaces the levels (one transaction), then adds
  /// the playlists. Ok(number of tracks that got a level from the file).
  Future<Result<int>> applyImport(LevelsImportPreview preview) async {
    try {
      final applied = _value(
        await _levels.replaceLevels(preview.backup.levels),
      );
      _value(
        await _playlists.addPermanentPlaylists(
          preview.playlistsToAdd,
          smart: preview.backup.smartPlaylists,
        ),
      );
      return Result.ok(applied);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// `playtier-levels-2026-11-30`.
  static String fileNameFor(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'playtier-levels-${date.year}-${two(date.month)}-${two(date.day)}';
  }

  /// Value of an Ok, or throws the error of an Error.
  static T _value<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Error(:final error) => throw error,
  };
}
