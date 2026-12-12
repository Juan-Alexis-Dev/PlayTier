import 'package:flutter/foundation.dart';

import '../../data/repositories/levels_backup_repository.dart';
import '../../data/repositories/levels_file_exception.dart';
import '../../data/services/local/file_service_exception.dart';
import '../../domain/models/result.dart';
import '../../l10n/app_text.dart';
import '../../shared/error_message.dart';

/// Result of an export/import step for the View: a short [message], and
/// whether it failed (dialog) or worked (snack bar).
typedef LevelsFileOutcome = ({bool failed, String message});

/// Settings → Like levels (FR-3.5): export the levels file, and import it
/// in two steps (summary, then apply).
class LevelsBackupViewModel extends ChangeNotifier {
  LevelsBackupViewModel(this._repo);

  final LevelsBackupRepository _repo;

  bool _busy = false;
  bool _disposed = false;

  /// True while a dialog is open or an import is applied (blocks taps).
  bool get busy => _busy;

  /// Saves the levels file. Null when cancelled or already busy.
  Future<LevelsFileOutcome?> export() async {
    if (_busy) return null;
    _setBusy(true);
    final result = await _repo.exportToFile();
    _setBusy(false);

    return switch (result) {
      Ok(value: null) => null,
      Ok(:final value?) => (
        failed: false,
        message: AppText.current.savedTo(value),
      ),
      Error(:final error) => (failed: true, message: _errorText(error)),
    };
  }

  /// Picks a levels file and returns its summary, or a failed outcome.
  /// Null when cancelled or already busy.
  Future<({LevelsImportPreview? preview, LevelsFileOutcome? outcome})?>
  pickImport() async {
    if (_busy) return null;
    _setBusy(true);
    final result = await _repo.pickImport();
    _setBusy(false);

    return switch (result) {
      Ok(value: null) => null,
      Ok(:final value?) => (preview: value, outcome: null),
      Error(:final error) => (
        preview: null,
        outcome: (failed: true, message: _errorText(error)),
      ),
    };
  }

  /// Applies a confirmed import.
  Future<LevelsFileOutcome> apply(LevelsImportPreview preview) async {
    _setBusy(true);
    final result = await _repo.applyImport(preview);
    _setBusy(false);

    switch (result) {
      case Ok(:final value):
        final texts = AppText.current;
        final added = preview.playlistsToAdd.length;
        return (
          failed: false,
          message: [
            texts.levelsImported(value),
            if (added > 0) texts.levelsPlaylistsAdded(added),
          ].join(' '),
        );
      case Error(:final error):
        return (failed: true, message: _errorText(error));
    }
  }

  /// Lines of the confirmation dialog (FR-3.5 summary).
  static List<String> summaryLines(LevelsImportPreview p) {
    final date = p.backup.exportedAt?.toLocal();
    final texts = AppText.current;
    return [
      if (date != null) texts.levelsFileFrom(_date(date)),
      texts.levelsWillGetLevel(p.tracksWithLevel),
      if (p.skippedTracks > 0) texts.levelsSkippedTracks(p.skippedTracks),
      texts.levelsOthersToOne,
      if (!p.playlistsChecked)
        texts.levelsPlaylistsUnchecked
      else ...[
        if (p.playlistsToAdd.isNotEmpty)
          texts.levelsPlaylistsToAdd(
            p.playlistsToAdd.length,
            p.playlistsToAdd.map((e) => e.name).join(', '),
          ),
        if (p.playlistsAlreadyKnown > 0)
          texts.levelsPlaylistsKnown(p.playlistsAlreadyKnown),
        if (p.playlistsMissing > 0)
          texts.levelsPlaylistsMissing(p.playlistsMissing),
      ],
    ];
  }

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String _errorText(Exception error) => switch (error) {
    LevelsFileException(:final errors) => errors.join('\n'),
    final FileServiceException e => fileErrorText(e),
    _ => AppText.current.levelsError,
  };

  void _setBusy(bool busy) {
    _busy = busy;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
