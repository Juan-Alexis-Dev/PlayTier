import 'dart:async';

import '../../../domain/models/playback_device.dart';
import '../../../domain/models/playback_exception.dart';
import '../../../domain/models/playback_state.dart';
import '../spotify/dto/spotify_device_dto.dart';
import '../spotify/dto/spotify_player_dto.dart';
import '../spotify/spotify_api_exception.dart';
import '../spotify/spotify_api_service.dart';
import 'playback_service.dart';

/// Desktop [PlaybackService] (Linux/Windows) using Spotify Connect through
/// the Web API (FR-11.3, FR-11.4).
///
/// The Spotify desktop app must be open to appear as a device. Between
/// polls, use `PlaybackState.positionAt`.
///
/// Adaptive polling (FR-11.4, NFR-3), only while [state] has listeners:
/// - window focused: every [playingInterval] while playing, every
///   [idleInterval] while paused or with nothing playing, and when the
///   track should end, to catch the next one without waiting;
/// - window not focused (another app, or minimized on Wayland, which does
///   not report it): every [unfocusedInterval];
/// - window hidden or app in the background: no polling;
/// - [commandSettleDelay] after a command (Spotify answers a command
///   before it applies it, so an immediate poll returns the old state),
///   and right away when the window gets the focus back
///   ([setWindowState]).
class ConnectPlaybackService implements PlaybackService {
  ConnectPlaybackService(
    this._api, {
    this.playingInterval = const Duration(seconds: 10),
    this.idleInterval = const Duration(seconds: 30),
    this.unfocusedInterval = const Duration(seconds: 60),
    Future<void> Function(Duration)? delay,
    DateTime Function()? clock,
  }) : _delay = delay ?? ((d) => Future<void>.delayed(d)),
       _clock = clock ?? DateTime.now;

  final SpotifyApiService _api;
  final Future<void> Function(Duration) _delay;
  final DateTime Function() _clock;

  /// Time between `GET /me/player` calls while playing.
  final Duration playingInterval;

  /// Time between calls while paused or with nothing playing.
  final Duration idleInterval;

  /// Time between calls while the window does not have the focus.
  final Duration unfocusedInterval;

  /// Smallest wait between polls (no sub-second polling, C-9).
  static const minDelay = Duration(seconds: 1);

  /// Extra wait after the expected end of a track, so Spotify has already
  /// moved to the next one.
  static const endOfTrackMargin = Duration(seconds: 1);

  /// Wait between a command and its confirmation poll. Polling at once
  /// often returned the old position or "still playing" (seek, pause).
  static const commandSettleDelay = Duration(seconds: 1);

  late final StreamController<PlaybackState?> _controller =
      StreamController.broadcast(onListen: _resume, onCancel: _stop);
  Timer? _timer;
  WindowState _window = WindowState.focused;
  PlaybackState? _last;

  @override
  Stream<PlaybackState?> get state => _controller.stream;

  @override
  Future<void> playContext(String contextUri, {int startIndex = 0}) async {
    final device = await _targetDevice();
    await _guard(
      () => _api.startPlayback(
        deviceId: device.id,
        contextUri: contextUri,
        offsetPosition: startIndex,
      ),
    );
    // Spotify needs a moment before it accepts the shuffle change (spike).
    await _delay(const Duration(milliseconds: 500));
    await _guard(() => _api.setShuffle(false, deviceId: device.id));
    // Like other commands: an immediate poll often returned the previous
    // track, so the start could not be confirmed (v0.8).
    unawaited(_delay(commandSettleDelay).then((_) => _refresh()));
  }

  @override
  Future<void> pause() => _command(_api.pausePlayback);

  @override
  Future<void> resume() => _command(_api.startPlayback);

  @override
  Future<void> next() => _command(_api.skipToNext);

  @override
  Future<void> previous() => _command(_api.skipToPrevious);

  /// No confirmation poll: the player state does not change.
  @override
  Future<void> addToQueue(String uri) => _guard(() => _api.addToQueue(uri));

  @override
  Future<void> seek(Duration position) => _command(() => _api.seek(position));

  @override
  Future<void> setRepeat(RepeatMode mode) =>
      _command(() => _api.setRepeat(mode.name));

  @override
  Future<List<PlaybackDevice>> getDevices() async {
    final devices = await _guard(_api.getDevices);
    return devices.map((d) => d.toDevice()).nonNulls.toList();
  }

  /// After the transfer, [_targetDevice] picks it as the active device.
  @override
  Future<void> transferTo(String deviceId) =>
      _command(() => _api.transferPlayback(deviceId));

  /// Adapts polling to the window (FR-11.4). Called from the app's
  /// lifecycle listener. Getting the focus back polls right away.
  void setWindowState(WindowState window) {
    if (window == _window) return;
    final previous = _window;
    _window = window;
    if (window == WindowState.hidden) {
      _stop();
    } else if (window == WindowState.focused ||
        previous == WindowState.hidden) {
      _resume();
    } else {
      _schedule(); // focused → unfocused: just slow down.
    }
  }

  @override
  Future<void> dispose() async {
    _stop();
    await _controller.close();
  }

  /// Active device, else the first usable computer, else any usable device.
  Future<SpotifyDeviceDto> _targetDevice() async {
    final devices = await _guard(_api.getDevices);
    final usable = devices.where((d) => d.id != null && !d.isRestricted);
    final device =
        usable.where((d) => d.isActive).firstOrNull ??
        usable.where((d) => d.type == 'Computer').firstOrNull ??
        usable.firstOrNull;
    if (device == null) {
      throw const PlaybackException(PlaybackErrorKind.noDevice);
    }
    return device;
  }

  /// Runs a simple command and refreshes the state once Spotify has
  /// applied it ([commandSettleDelay]).
  Future<void> _command(Future<void> Function() action) async {
    await _guard(action);
    unawaited(_delay(commandSettleDelay).then((_) => _refresh()));
  }

  /// Maps Web API errors to [PlaybackException].
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on SpotifyApiException catch (e) {
      throw PlaybackException(
        e.statusCode == 404
            ? PlaybackErrorKind.noDevice
            : PlaybackErrorKind.rejected,
        e.message,
      );
    }
  }

  bool get _shouldPoll =>
      _window != WindowState.hidden &&
      _controller.hasListener &&
      !_controller.isClosed;

  void _resume() => unawaited(_refresh());

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Polls now and schedules the next poll from the new state.
  Future<void> _refresh() async {
    if (!_shouldPoll) return;
    _stop(); // A command poll replaces the scheduled one.
    try {
      final player = await _api.getPlayer();
      _last = toState(player, _clock());
      if (!_controller.isClosed) _controller.add(_last);
    } on Exception {
      // Keep the last state; the next poll tries again.
    }
    _schedule();
  }

  void _schedule() {
    _stop();
    if (!_shouldPoll) return;
    final wait = _window == WindowState.unfocused
        ? unfocusedInterval
        : nextPollDelay(
            _last,
            _clock(),
            playing: playingInterval,
            idle: idleInterval,
          );
    _timer = Timer(wait, () => unawaited(_refresh()));
  }

  /// How long to wait before the next poll for [state] read at [now].
  ///
  /// Playing: [playing], or less when the track ends sooner (end +
  /// [endOfTrackMargin]). Paused or nothing playing: [idle]. Never less
  /// than [minDelay]. Visible for tests.
  static Duration nextPollDelay(
    PlaybackState? state,
    DateTime now, {
    required Duration playing,
    required Duration idle,
  }) {
    if (state == null || !state.isPlaying) return idle;
    final remaining = state.duration - state.positionAt(now);
    if (state.duration > Duration.zero && remaining < playing) {
      final untilNext = remaining + endOfTrackMargin;
      return untilNext < minDelay ? minDelay : untilNext;
    }
    return playing;
  }

  /// Converts a Web API player into a [PlaybackState] read at [now].
  /// Visible for tests.
  static PlaybackState? toState(SpotifyPlayerDto? player, DateTime now) {
    final uri = player?.trackUri;
    if (player == null || uri == null) return null;
    return PlaybackState(
      trackUri: uri,
      trackName: player.trackName ?? '',
      artistNames: player.artistNames,
      albumName: player.albumName ?? '',
      duration: Duration(milliseconds: player.durationMs ?? 0),
      position: Duration(milliseconds: player.progressMs),
      isPlaying: player.isPlaying,
      updatedAt: now,
      isShuffling: player.shuffleState,
      repeatMode:
          RepeatMode.values.asNameMap()[player.repeatState] ?? RepeatMode.off,
      contextUri: player.contextUri,
      deviceName: player.device?.name,
      coverUrl: player.coverUrl,
    );
  }
}

/// What the desktop window looks like to the user, for polling (FR-11.4).
enum WindowState {
  /// Visible and focused.
  focused,

  /// Visible without the focus, or minimized where the system cannot tell
  /// (Wayland).
  unfocused,

  /// Hidden, minimized (where reported) or in the background.
  hidden,
}
