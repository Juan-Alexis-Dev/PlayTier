import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/lyrics_repository.dart';
import '../../domain/engines/lyrics_sync.dart';
import '../../domain/models/lyrics.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/result.dart';
import '../../shared/error_message.dart';
import '../player/player_view_model.dart';
import '../../l10n/app_text.dart';

/// State of the Lyrics screen (FR-13).
///
/// Follows the app-wide [PlayerViewModel]: loads the lyrics of whatever
/// Spotify plays and reloads when the track changes. The current line
/// comes from the interpolated position ([PlaybackState.positionAt]), so
/// it adds **no Spotify polling** (FR-13.3): a local timer ([tick]) only
/// re-checks the line, and notifies when it changes.
class LyricsViewModel extends ChangeNotifier {
  LyricsViewModel({
    required this._lyrics,
    required this._player,
    DateTime Function()? clock,
    this.tick = const Duration(milliseconds: 200),
  }) : _clock = clock ?? DateTime.now;

  final LyricsRepository _lyrics;
  final PlayerViewModel _player;
  final DateTime Function() _clock;

  /// How often the current line is re-checked while playing.
  final Duration tick;

  Lyrics? _loaded;

  /// Track the [_loaded] lyrics belong to.
  String? _loadedUri;

  /// Track of the last request; older answers are ignored.
  String? _requestedUri;

  bool _loading = false;
  String? _error;
  int? _lastLine;
  Timer? _ticker;
  bool _disposed = false;

  /// Current track; null when nothing is playing.
  PlaybackState? get track => _player.state;

  /// "Playing from" name, if known.
  String? get contextName => _player.contextName;

  bool get loading => _loading;

  /// Message for the View, or null.
  String? get error => _error;

  /// Lyrics of the current track; null while loading, after an error or
  /// when the track has none.
  Lyrics? get lyrics => _loadedUri == _player.state?.trackUri ? _loaded : null;

  /// Index of the line to highlight, or null (not synced, before the first
  /// line, nothing playing).
  int? get currentLine {
    final lyrics = this.lyrics;
    final state = _player.state;
    if (lyrics == null || !lyrics.isSynced || state == null) return null;
    return LyricsSync.currentLine(lyrics.lines, state.positionAt(_clock()));
  }

  /// Starts following the player. Call once.
  void init() {
    _player.addListener(_onPlayer);
    _onPlayer();
  }

  /// Loads the lyrics of the current track again (after an error).
  Future<void> retry() async {
    final state = _player.state;
    if (state != null) await _load(state);
  }

  void _onPlayer() {
    final state = _player.state;
    if (state == null) {
      _requestedUri = null;
      _loading = false;
      _error = null;
    } else if (state.trackUri != _requestedUri) {
      unawaited(_load(state));
      return;
    }
    _lastLine = currentLine;
    _updateTicker();
    _notify();
  }

  Future<void> _load(PlaybackState state) async {
    final uri = state.trackUri;
    _requestedUri = uri;
    _loading = true;
    _error = null;
    _updateTicker();
    _notify();

    final result = await _lyrics.get(state);
    if (_disposed || _requestedUri != uri) return;
    switch (result) {
      case Ok(:final value):
        _loaded = value;
        _loadedUri = uri;
      case Error(:final error):
        _error = describeError(
          error,
          fallback: AppText.current.lyricsLoadFailed,
        );
    }
    _loading = false;
    _lastLine = currentLine;
    _updateTicker();
    _notify();
  }

  /// Runs the timer only while synced lyrics are shown and playing.
  void _updateTicker() {
    final needed =
        (_player.state?.isPlaying ?? false) && (lyrics?.isSynced ?? false);
    if (needed) {
      _ticker ??= Timer.periodic(tick, (_) => _onTick());
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  void _onTick() {
    final line = currentLine;
    if (line == _lastLine) return;
    _lastLine = line;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _player.removeListener(_onPlayer);
    _ticker?.cancel();
    super.dispose();
  }
}
