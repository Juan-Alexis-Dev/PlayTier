import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../data/repositories/app_background_repository.dart';
import '../../data/repositories/playback_cover_repository.dart';
import '../../data/services/local/file_service_exception.dart';
import '../../domain/models/result.dart';
import '../../l10n/app_text.dart';
import '../../shared/error_message.dart';

/// App-wide background image (Settings → Palette): `App` draws it behind
/// every screen; Settings picks and removes it.
class AppBackgroundViewModel extends ChangeNotifier {
  AppBackgroundViewModel(this._repo);

  final AppBackgroundRepository _repo;

  ImageProvider? _image;
  bool _busy = false;

  /// The background, decoded once; null for none.
  ImageProvider? get image => _image;

  /// While the file dialog is open or the image is being saved.
  bool get busy => _busy;

  /// Loads the saved image. Call once at startup.
  Future<void> load() async {
    try {
      final bytes = await _repo.load();
      _image = bytes == null ? null : MemoryImage(bytes);
    } on Exception catch (e) {
      debugPrint('App background not loaded: $e');
    }
    notifyListeners();
  }

  /// Asks for an image. Returns a message for a snack bar, or null when
  /// cancelled.
  Future<String?> pick() async {
    if (_busy) return null;
    _setBusy(true);
    final result = await _repo.pick();
    final String? message;
    switch (result) {
      case Ok(value: null):
        message = null;
      case Ok(:final value):
        _image = MemoryImage(value!);
        message = AppText.current.appBackgroundUpdated;
      case Error(:final error):
        message = errorText(error);
    }
    _setBusy(false);
    return message;
  }

  /// Back to the plain palette background.
  Future<String?> remove() async {
    if (_busy) return null;
    _setBusy(true);
    final result = await _repo.remove();
    if (result is Ok) _image = null;
    _setBusy(false);
    return result is Ok ? null : AppText.current.appBackgroundFailed;
  }

  @visibleForTesting
  static String errorText(Object error) => switch (error) {
    final FileServiceException e => fileErrorText(e),
    CoverException(kind: CoverErrorKind.invalidImage) =>
      AppText.current.coverInvalid,
    _ => AppText.current.appBackgroundFailed,
  };

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
