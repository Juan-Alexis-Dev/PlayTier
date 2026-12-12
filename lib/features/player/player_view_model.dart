import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/levels_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playback_repository.dart';
import '../../domain/models/like_level.dart';
import '../../domain/models/playback_device.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/result.dart';
import '../../shared/playback_error_message.dart';
import '../../l10n/app_text.dart';

/// App-wide player state, shared by the mini-player and Now Playing.
///
/// Listens to the player and the like levels only while the user is
/// logged in ([init]), so
/// desktop does not poll Spotify before login. While playing, it notifies
/// once per second so the position (estimated with
/// [PlaybackState.positionAt]) moves smoothly between desktop polls.
///
/// Play/pause and seek update the state **before** Spotify answers, so
/// the slider and the lyrics move at once. For [staleStateWindow] after
/// such a command, player states of the same track that contradict it
/// (old position, old play/pause) are ignored: desktop polls and Android
/// pushes can still carry the old state for a moment.
///
/// Commands return an error message for the View, or null on success.
class PlayerViewModel extends ChangeNotifier {
  PlayerViewModel({
    required this._playback,
    required this._levels,
    required this._library,
    required this._loggedIn,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final PlaybackRepository _playback;
  final LevelsRepository _levels;
  final LibraryRepository _library;
  final ValueListenable<bool> _loggedIn;
  final DateTime Function() _clock;

  /// How long states that contradict the last command are ignored.
  static const staleStateWindow = Duration(seconds: 3);

  /// Position difference still taken as "the same" (network delay).
  static const positionTolerance = Duration(milliseconds: 1500);

  StreamSubscription<PlaybackState?>? _subscription;
  StreamSubscription<Map<String, int>>? _levelsSubscription;
  Timer? _ticker;
  PlaybackState? _state;
  Map<String, int> _levelsById = const {};
  bool _levelsLoaded = false;
  bool _addingToMain = false;

  /// State set by the last play/pause/seek, until a player state confirms
  /// it or [_expectedUntil] passes.
  PlaybackState? _expected;
  DateTime? _expectedUntil;

  /// Tracks added from here that the levels do not show yet (the sync can
  /// take a moment), so the button is not offered twice.
  final Set<String> _addedUris = {};

  /// Current player state; null when nothing is playing.
  PlaybackState? get state => _state;

  bool get isPlaying => _state?.isPlaying ?? false;

  /// Name of the playlist the app started ("Playing from"), if known.
  String? get contextName {
    final state = _state;
    return state == null ? null : _playback.contextNameOf(state);
  }

  /// Like level of the current track; null when it is not in the main
  /// playlist (every main track has a level row after sync).
  int? get currentLevel {
    final state = _state;
    return state == null ? null : _levelsById[state.trackId];
  }

  /// The current track is not in the main playlist: stars are disabled
  /// and "Add to main playlist" is offered (FR-12.4).
  /// Waits for the first levels, so it does not flash on open.
  bool get canAddToMain =>
      _levelsLoaded &&
      _state != null &&
      currentLevel == null &&
      !_addedUris.contains(_state?.trackUri);

  /// The current track is a smart shuffle suggestion (FR-19.3): Now
  /// Playing offers "Not interested" next to "Add to main playlist".
  bool get isSuggestion => _playback.isSuggestion(_state?.trackUri);

  /// "Not interested": never suggested again, and skipped now (FR-19.3).
  Future<String?> notInterested() {
    final uri = _state?.trackUri;
    if (uri == null) return Future.value();
    return _command(() => _playback.dismissSuggestion(uri.split(':').last));
  }

  /// The current track was added and is waiting for the sync to show it
  /// in the main playlist (stars still disabled).
  bool get waitingForSync {
    final state = _state;
    return state != null &&
        currentLevel == null &&
        _addedUris.contains(state.trackUri);
  }

  /// True while [addToMainPlaylist] runs.
  bool get addingToMain => _addingToMain;

  /// Estimated position now.
  Duration get position => _state?.positionAt(_clock()) ?? Duration.zero;

  /// Position as a fraction 0–1 of the track duration.
  double get progress {
    final duration = _state?.duration ?? Duration.zero;
    if (duration == Duration.zero) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  /// Starts following the login state. Call once.
  void init() {
    _loggedIn.addListener(_onLoginChanged);
    _onLoginChanged();
  }

  Future<String?> togglePlayPause() async {
    final before = _state;
    if (before == null) return null;

    final now = _clock();
    final after = before.copyWith(
      isPlaying: !before.isPlaying,
      position: before.positionAt(now),
      updatedAt: now,
    );
    return _optimistic(
      before,
      after,
      before.isPlaying ? _playback.pause : _playback.resume,
    );
  }

  Future<String?> next() => _command(_playback.next);
  Future<String?> previous() => _command(_playback.previous);

  Future<String?> seek(Duration position) async {
    final before = _state;
    if (before == null) return null;

    final after = before.copyWith(position: position, updatedAt: _clock());
    return _optimistic(before, after, () => _playback.seek(position));
  }

  /// Off → whole playlist → this track → off.
  Future<String?> cycleRepeat() async {
    final before = _state;
    if (before == null) return null;

    final next = switch (before.repeatMode) {
      RepeatMode.off => RepeatMode.context,
      RepeatMode.context => RepeatMode.track,
      RepeatMode.track => RepeatMode.off,
    };
    final message = await _command(() => _playback.setRepeat(next));
    if (message == null && identical(_state, before)) {
      _setState(before.copyWith(repeatMode: next));
    }
    return message;
  }

  /// Devices where Spotify is open, or an error message (FR-11.2).
  Future<({List<PlaybackDevice> devices, String? error})> loadDevices() async {
    final result = await _playback.getDevices();
    return switch (result) {
      Ok(:final value) => (devices: value, error: null),
      Error(:final error) => (
        devices: const <PlaybackDevice>[],
        error: playbackErrorMessage(error),
      ),
    };
  }

  /// Plays on [device] from now on (e.g. the PC from the phone).
  Future<String?> transferTo(PlaybackDevice device) =>
      _command(() => _playback.transferTo(device.id));

  /// Sets the like level of the current track (FR-12.3).
  Future<String?> setLevel(int value) async {
    final state = _state;
    if (state == null || currentLevel == null) return null;

    final result = await _levels.setLevel(state.trackId, LikeLevel(value));
    return switch (result) {
      Ok() => null,
      Error() => AppText.current.errorSaveLevel,
    };
  }

  /// Adds the current track to the main playlist. When the sync writes it,
  /// the levels stream gives it level 1 and the stars become enabled.
  Future<String?> addToMainPlaylist() async {
    final state = _state;
    if (state == null || _addingToMain || !canAddToMain) return null;
    _addingToMain = true;
    notifyListeners();

    final result = await _library.addToMain(state.trackUri);
    if (result case Ok()) _addedUris.add(state.trackUri);

    _addingToMain = false;
    notifyListeners();
    return switch (result) {
      Ok() => null,
      Error() => AppText.current.errorAddToMain,
    };
  }

  void _onLoginChanged() {
    if (_loggedIn.value) {
      _subscription ??= _playback.state.listen(_onPlayerState);
      _levelsSubscription ??= _levels.watchLevels().listen((levels) {
        _levelsById = levels;
        _levelsLoaded = true;
        notifyListeners();
      });
    } else {
      unawaited(_subscription?.cancel());
      unawaited(_levelsSubscription?.cancel());
      _subscription = null;
      _levelsSubscription = null;
      _levelsById = const {};
      _levelsLoaded = false;
      _setState(null);
    }
  }

  /// Shows [after] at once and sends [action]. On error, goes back to
  /// [before] (unless a newer state arrived meanwhile).
  Future<String?> _optimistic(
    PlaybackState before,
    PlaybackState after,
    Future<Result<void>> Function() action,
  ) async {
    _expected = after;
    _expectedUntil = _clock().add(staleStateWindow);
    _setState(after);

    final message = await _command(action);
    if (message != null) {
      _expected = null;
      if (identical(_state, after)) _setState(before);
    }
    return message;
  }

  void _onPlayerState(PlaybackState? state) {
    if (_isStale(state)) return;
    _setState(state);
  }

  /// True for a state of the expected track that contradicts the last
  /// command, within [staleStateWindow]. A matching state confirms the
  /// command and ends the window; another track is always accepted.
  bool _isStale(PlaybackState? incoming) {
    final expected = _expected;
    final until = _expectedUntil;
    if (expected == null || until == null) return false;

    final now = _clock();
    if (now.isAfter(until) ||
        incoming == null ||
        incoming.trackUri != expected.trackUri) {
      _expected = null;
      return false;
    }
    final drift = (incoming.positionAt(now) - expected.positionAt(now)).abs();
    final stale =
        incoming.isPlaying != expected.isPlaying || drift > positionTolerance;
    if (!stale) _expected = null;
    return stale;
  }

  void _setState(PlaybackState? state) {
    _state = state;
    if (isPlaying) {
      _ticker ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => notifyListeners(),
      );
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
    notifyListeners();
  }

  Future<String?> _command(Future<Result<void>> Function() action) async {
    final result = await action();
    return switch (result) {
      Ok() => null,
      Error(:final error) => playbackErrorMessage(error),
    };
  }

  @override
  void dispose() {
    _loggedIn.removeListener(_onLoginChanged);
    unawaited(_subscription?.cancel());
    unawaited(_levelsSubscription?.cancel());
    _ticker?.cancel();
    super.dispose();
  }
}
