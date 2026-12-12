import 'package:flutter/foundation.dart';

import '../../data/repositories/about_repository.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/result.dart';
import '../../domain/models/track_about.dart';
import '../../shared/error_message.dart';
import '../../l10n/app_text.dart';

/// State of the About sheet (FR-14) for one track.
///
/// Created by the sheet with the track that was playing when it opened,
/// so the text does not jump if Spotify moves to the next track.
class AboutViewModel extends ChangeNotifier {
  AboutViewModel(this._repo, this.track);

  final AboutRepository _repo;

  /// Track shown by the sheet.
  final PlaybackState track;

  bool _loading = false;
  TrackAbout? _about;
  String? _error;
  bool _disposed = false;

  bool get loading => _loading;

  /// Loaded info; null while loading or after an error.
  TrackAbout? get about => _about;

  /// Message for the View, or null.
  String? get error => _error;

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    _notify();

    final result = await _repo.get(track);
    switch (result) {
      case Ok(:final value):
        _about = value;
      case Error(:final error):
        _error = describeError(
          error,
          fallback: AppText.current.aboutLoadFailed,
        );
    }
    _loading = false;
    _notify();
  }

  /// The sheet may close before [load] ends.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
