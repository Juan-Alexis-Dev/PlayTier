import 'package:flutter/foundation.dart';

import '../../data/repositories/playback_cover_repository.dart';
import '../../data/services/local/file_service_exception.dart';
import '../../domain/models/result.dart';

/// Settings → Playback cover: shows the cover of "PlayTier — Playback",
/// imports a JPEG/PNG and goes back to the default one.
class PlaybackCoverViewModel extends ChangeNotifier {
  PlaybackCoverViewModel(this._repo);

  final PlaybackCoverRepository _repo;

  Uint8List? _preview;
  bool _custom = false;
  bool _busy = false;
  bool _disposed = false;

  /// JPEG bytes of the current cover; null while loading or if the
  /// default asset could not be read.
  Uint8List? get preview => _preview;

  /// Whether the user imported a cover ("Use default" is shown).
  bool get isCustom => _custom;

  bool get busy => _busy;

  Future<void> load() async {
    try {
      _custom = await _repo.hasCustomCover();
      _preview = await _repo.currentCoverBytes();
    } on Exception catch (e) {
      debugPrint('Playback cover preview failed: $e');
    }
    _notify();
  }

  /// Picks and uploads an image. Returns a message for a snack bar, or
  /// null when cancelled or busy.
  Future<String?> import() async {
    if (_busy) return null;
    _setBusy(true);
    final result = await _repo.importCover();
    await load();
    _setBusy(false);
    return switch (result) {
      Ok(value: false) => null,
      Ok() => 'Cover updated.',
      Error(:final error) => errorText(error),
    };
  }

  /// Goes back to the default cover. Returns a message for a snack bar.
  Future<String?> useDefault() async {
    if (_busy) return null;
    _setBusy(true);
    final result = await _repo.useDefault();
    await load();
    _setBusy(false);
    return switch (result) {
      Ok() => 'Default cover restored.',
      Error(:final error) => errorText(error),
    };
  }

  @visibleForTesting
  static String errorText(Object error) => switch (error) {
        FileServiceException(:final message) => message,
        CoverException(kind: CoverErrorKind.invalidImage) =>
          'Choose a JPEG or PNG image.',
        CoverException(kind: CoverErrorKind.missingPermission) =>
          'Saved. Log out and log in again to let PlayTier change the '
              'cover in Spotify.',
        _ => 'Saved. It will be uploaded the next time you play something.',
      };

  void _setBusy(bool value) {
    _busy = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}