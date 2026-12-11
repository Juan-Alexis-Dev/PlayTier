import 'dart:async';
import 'dart:math';

import '../../domain/engines/weighted_shuffle.dart';
import '../../domain/models/playback_device.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/result.dart';
import '../../domain/models/shuffle_mode.dart';
import '../../domain/models/track.dart';
import '../services/playback/playback_service.dart';
import 'levels_repository.dart';
import 'play_queue_repository.dart';
import 'playback_cover_repository.dart';
import 'playlist_repository.dart';

/// Playback of Spotify playlists through the platform [PlaybackService].
///
/// Returns [Result]s so no exception reaches a View.
///
/// Weighted shuffle (FR-4): [playShuffled] writes one round to the playback
/// playlist and plays it in order. In [ShuffleMode.normal] every track is
/// once per round; in [ShuffleMode.byLevels] its level is its number of
/// copies (FR-4.8). While the session is active, this
/// repository follows the player and, a few tracks before the end, appends
/// a new round (with the current levels) so playback never stops (FR-4.5).
/// If the app is closed, Spotify simply plays what was already written.
///
/// Starting playback (v0.8):
/// - [playList], [playTracks] and [playShuffled] run one at a time; a new
///   call replaces the one still preparing (that one stops before playing
///   and returns `Ok`), so the last tap always wins.
/// - Right after the playback playlist is rewritten, Spotify sometimes
///   plays its previous content. [playTracks] and [playShuffled] watch the
///   player for the expected first track and, if it does not show up
///   within [startTimeout], start the playlist again (at most
///   [maxStartRetries] times).
class PlaybackRepository {
  PlaybackRepository(
    this._service, {
    required this._playlists,
    required this._levels,
    Random? random,
    this.startTimeout = const Duration(seconds: 4),
    this._cover,
    this._playQueue,
  }) : _random = random ?? Random();

  final PlaybackService _service;
  final PlaylistRepository _playlists;
  final LevelsRepository _levels;
  final Random _random;

  /// Uploads the cover of the playback playlist after it is written
  /// (once; in the background).
  final PlaybackCoverRepository? _cover;

  /// Told what PlayTier starts, so the Queue sheet can show it (FR-18).
  final PlayQueueRepository? _playQueue;

  /// How long to wait for the expected first track before starting the
  /// playback playlist again.
  final Duration startTimeout;

  /// Extra starts when Spotify keeps playing the old content.
  static const maxStartRetries = 2;

  /// The next round is appended when this many tracks (or fewer) are left.
  static const appendAhead = 3;

  /// Spotify limit of items per playlist; no rounds are appended past it.
  static const maxPlaylistItems = 10000;

  /// How far forward/backward a new track is searched in the queue
  /// (skips missed between two desktop polls, or "previous").
  static const _searchWindow = 20;

  // Shuffle session (null tracks = no session).
  List<Track>? _shuffleTracks;
  ShuffleMode _shuffleMode = ShuffleMode.byLevels;
  String? _shuffleContextId;
  final List<Track> _queue = [];
  int _cursor = 0;

  /// Track that must play before the session follows the player: the
  /// first one after a start, or the one jumped to. Older states (desktop
  /// polls) are ignored until then.
  String? _waitingFor;
  bool _appending = false;
  int _sessionId = 0;
  StreamSubscription<PlaybackState?>? _shuffleSub;

  // What the app last started, to show "Playing from" (FR-12.1).
  String? _contextName;
  String? _contextId;

  // Tracks added to Spotify's queue that have not played yet, and the
  // one playing now. A shuffle session lets them play without ending.
  final List<String> _queuedUris = [];
  String? _playingQueued;
  static const _maxQueued = 50;

  // One start at a time; the newest request wins.
  int _request = 0;
  Future<void> _lastRequest = Future.value();

  // Check that Spotify plays the list that was just written.
  int _checkId = 0;
  StreamSubscription<PlaybackState?>? _checkSub;
  Timer? _checkTimer;

  /// Player state; null when nothing is playing.
  Stream<PlaybackState?> get state => _service.state;

  /// Whether a weighted shuffle session is running.
  bool get isShuffleActive => _shuffleTracks != null;

  /// Name given to the last [playList] / [playShuffled] call, while
  /// [state] still plays that context; otherwise null.
  ///
  /// Android does not report the context, so there the name is kept until
  /// the app starts something else.
  String? contextNameOf(PlaybackState state) {
    final id = _contextId;
    if (id == null) return null;
    final uri = state.contextUri;
    if (uri != null && !uri.endsWith(id)) return null;
    return _contextName;
  }

  /// Plays the Spotify playlist [contextUri] in order from [startIndex]
  /// (e.g. `spotify:playlist:<id>`). Ends any shuffle session.
  /// [name] is shown as "Playing from" in Now Playing.
  ///
  /// [tracks] are the playlist's tracks in its order, for the Queue sheet
  /// (FR-18); without them the queue is unknown.
  Future<Result<void>> playList(
    String contextUri, {
    int startIndex = 0,
    String? name,
    List<Track>? tracks,
  }) {
    return _exclusive((isStale) async {
      await stopShuffle();
      final result = await _run(
        () => _service.playContext(contextUri, startIndex: startIndex),
      );
      if (result is Ok) {
        _setContext(contextUri, name);
        final queue = _playQueue;
        if (queue != null) {
          if (tracks == null || tracks.isEmpty) {
            await queue.clear();
          } else {
            // The list on screen skips local, unplayable and repeated
            // items, so its positions may not be the playlist's.
            await queue.start(
              tracks,
              contextUri: contextUri,
              index: startIndex,
              name: name,
              canJump: false,
            );
          }
        }
      }
      return result;
    });
  }

  /// Writes [tracks] to the playback playlist in this order and plays it
  /// from [startIndex] (temporary list, FR-5.5). Ends any shuffle session.
  /// [name] is shown as "Playing from" in Now Playing.
  Future<Result<void>> playTracks(
    List<Track> tracks, {
    int startIndex = 0,
    String? name,
  }) {
    return _exclusive((isStale) async {
      await stopShuffle();
      if (tracks.isEmpty) return const Result.ok(null);
      final index = startIndex.clamp(0, tracks.length - 1);

      final written = await _playlists.writePlaybackPlaylist([
        for (final t in tracks) t.uri,
      ]);
      // Not a `final` assigned inside a switch: captured by the closure
      // below, that crashed the AOT compiler (release builds, Dart 3.14).
      if (written case Error(:final error)) return Result.error(error);
      final contextUri = (written as Ok<String>).value;
      _uploadCover(contextUri);
      if (isStale()) return const Result.ok(null);

      final result = await _run(
        () => _startChecked(contextUri, index, tracks[index].uri),
      );
      if (result is Ok) {
        _setContext(contextUri, name);
        await _playQueue?.start(
          tracks,
          contextUri: contextUri,
          index: index,
          name: name,
        );
      }
      return result;
    });
  }

  /// Starts a shuffle of [tracks] (FR-4) in [mode]: writes a new first
  /// round to the playback playlist and plays it from the start. Later
  /// rounds use the same mode. [name] is shown as "Playing from" in Now
  /// Playing.
  Future<Result<void>> playShuffled(
    List<Track> tracks, {
    String? name,
    ShuffleMode mode = ShuffleMode.byLevels,
  }) {
    return _exclusive((isStale) async {
      await stopShuffle();
      if (tracks.isEmpty) return const Result.ok(null);

      try {
        _shuffleMode = mode;
        final round = await _nextRound(tracks);
        if (isStale()) return const Result.ok(null);

        final written = await _playlists.writePlaybackPlaylist([
          for (final t in round) t.uri,
        ]);
        // Same shape as playTracks (AOT compiler crash).
        if (written case Error(:final error)) return Result.error(error);
        final contextUri = (written as Ok<String>).value;
        _uploadCover(contextUri);
        if (isStale()) return const Result.ok(null);

        // The session listens before playing, so the first player state
        // (pushed at once on Android) is not missed.
        _sessionId++;
        _shuffleTracks = tracks;
        _shuffleContextId = contextUri.split(':').last;
        _queue
          ..clear()
          ..addAll(round);
        _cursor = 0;
        _waitingFor = round.first.uri;
        _shuffleSub = _service.state.listen(_onState);

        await _startChecked(contextUri, 0, round.first.uri);
        _setContext(contextUri, name);
        await _playQueue?.start(round, contextUri: contextUri, name: name);
        return const Result.ok(null);
      } on Exception catch (e) {
        await stopShuffle();
        return Result.error(e);
      }
    });
  }

  /// Ends the shuffle session. What was already written keeps playing.
  Future<void> stopShuffle() async {
    _cancelCheck();
    _playingQueued = null;
    _sessionId++;
    _shuffleTracks = null;
    _shuffleContextId = null;
    _queue.clear();
    await _shuffleSub?.cancel();
    _shuffleSub = null;
  }

  Future<Result<void>> pause() => _run(_service.pause);
  Future<Result<void>> resume() => _run(_service.resume);
  Future<Result<void>> next() => _run(_service.next);
  Future<Result<void>> previous() => _run(_service.previous);

  Future<Result<void>> seek(Duration position) =>
      _run(() => _service.seek(position));

  Future<Result<void>> setRepeat(RepeatMode mode) =>
      _run(() => _service.setRepeat(mode));

  /// Adds [track] to Spotify's queue: it plays after the current track,
  /// then the list goes on. A shuffle session keeps going.
  Future<Result<void>> addToQueue(Track track) async {
    final result = await _run(() => _service.addToQueue(track.uri));
    if (result is Ok) {
      _queuedUris.add(track.uri);
      if (_queuedUris.length > _maxQueued) _queuedUris.removeAt(0);
      unawaited(_playQueue?.addQueued(track));
    }
    return result;
  }

  /// Plays the track at [index] of the Queue sheet's round (FR-18.5):
  /// starts the same context from that position and checks that Spotify
  /// really moves there. A shuffle session keeps going from that track.
  Future<Result<void>> jumpTo(int index) {
    return _exclusive((isStale) async {
      final queue = _playQueue?.current;
      final contextUri = queue?.contextUri;
      if (queue == null ||
          contextUri == null ||
          !queue.canJump ||
          index < 0 ||
          index >= queue.items.length) {
        return const Result.ok(null);
      }
      final uri = queue.items[index].uri;

      // The session's round is the same list: move its position too, so
      // it does not take the jump as "something else is playing".
      if (_shuffleTracks != null &&
          index < _queue.length &&
          _queue[index].uri == uri) {
        _cursor = index;
        _waitingFor = uri;
      }
      final result = await _run(() => _startChecked(contextUri, index, uri));
      if (result is Ok) await _playQueue?.jumpedTo(index);
      return result;
    });
  }

  /// Devices where Spotify is open (FR-11.2).
  Future<Result<List<PlaybackDevice>>> getDevices() async {
    try {
      return Result.ok(await _service.getDevices());
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Moves playback to [deviceId]. A shuffle session keeps going: the
  /// context does not change.
  Future<Result<void>> transferTo(String deviceId) =>
      _run(() => _service.transferTo(deviceId));

  /// Runs [action] after the previous start finished. Calling it again
  /// makes the running action stale: it checks `isStale()` between steps
  /// and stops without playing.
  Future<Result<void>> _exclusive(
    Future<Result<void>> Function(bool Function() isStale) action,
  ) {
    final id = ++_request;
    _cancelCheck();
    bool isStale() => id != _request;

    final previous = _lastRequest;
    final done = Completer<void>();
    _lastRequest = done.future;
    return previous.then((_) async {
      try {
        if (isStale()) return const Result.ok(null);
        return await action(isStale);
      } finally {
        done.complete();
      }
    });
  }

  /// Plays [contextUri] from [startIndex], then checks in the background
  /// that Spotify reports [expectedUri]. If it does not within
  /// [startTimeout] (old playlist content), plays it again, at most
  /// [maxStartRetries] times. Throws if the first start fails.
  Future<void> _startChecked(
    String contextUri,
    int startIndex,
    String expectedUri,
  ) async {
    _cancelCheck();
    final id = _checkId;
    var retries = 0;

    void arm() {
      if (id != _checkId) return;
      _checkTimer = Timer(startTimeout, () async {
        if (id != _checkId) return;
        if (retries >= maxStartRetries) {
          _cancelCheck(); // Give up: something is playing anyway.
          return;
        }
        retries++;
        try {
          await _service.playContext(contextUri, startIndex: startIndex);
          arm();
        } on Exception {
          if (id == _checkId) _cancelCheck();
        }
      });
    }

    _checkSub = _service.state.listen((state) {
      if (id == _checkId && state?.trackUri == expectedUri) _cancelCheck();
    });
    try {
      await _service.playContext(contextUri, startIndex: startIndex);
    } on Exception {
      if (id == _checkId) _cancelCheck();
      rethrow;
    }
    arm();
  }

  void _uploadCover(String contextUri) {
    final cover = _cover;
    if (cover != null) {
      unawaited(cover.ensureUploaded(contextUri.split(':').last));
    }
  }

  void _cancelCheck() {
    _checkId++;
    _checkTimer?.cancel();
    _checkTimer = null;
    unawaited(_checkSub?.cancel());
    _checkSub = null;
  }

  void _setContext(String contextUri, String? name) {
    _contextId = name == null ? null : contextUri.split(':').last;
    _contextName = name;
  }

  void _onState(PlaybackState? state) {
    if (state == null || _queue.isEmpty) return;

    // Ignore old states (desktop polling) until the round really starts
    // (or the jumped-to track plays).
    final waitingFor = _waitingFor;
    if (waitingFor != null) {
      if (state.trackUri != waitingFor) return;
      _waitingFor = null;
    }

    // A queued track plays in between: keep the round and the cursor.
    if (state.trackUri == _playingQueued) return;
    if (_queuedUris.remove(state.trackUri)) {
      _playingQueued = state.trackUri;
      return;
    }
    _playingQueued = null;

    final context = state.contextUri;
    if (context != null && !context.endsWith(_shuffleContextId!)) {
      unawaited(stopShuffle()); // The user played something else.
      return;
    }

    if (state.trackUri != _queue[_cursor].uri) {
      final index = _find(state.trackUri);
      if (index == null) {
        unawaited(stopShuffle());
        return;
      }
      _cursor = index;
    }

    if (_queue.length - _cursor <= appendAhead) unawaited(_appendRound());
  }

  /// Index of [uri] near the cursor: forward first (next / skips), then
  /// backward (previous), then the start (Spotify repeated the playlist).
  int? _find(String uri) {
    final end = min(_queue.length - 1, _cursor + _searchWindow);
    for (var i = _cursor + 1; i <= end; i++) {
      if (_queue[i].uri == uri) return i;
    }
    final start = max(0, _cursor - _searchWindow);
    for (var i = _cursor - 1; i >= start; i--) {
      if (_queue[i].uri == uri) return i;
    }
    return _queue.first.uri == uri ? 0 : null;
  }

  Future<void> _appendRound() async {
    final tracks = _shuffleTracks;
    if (_appending || tracks == null) return;
    _appending = true;
    final session = _sessionId;
    try {
      final round = await _nextRound(tracks, avoidFirst: _queue.last.id);
      if (_queue.length + round.length > maxPlaylistItems) return;

      final result = await _playlists.appendToPlaybackPlaylist([
        for (final t in round) t.uri,
      ]);
      if (result is Ok && session == _sessionId) {
        _queue.addAll(round);
        unawaited(_playQueue?.append(round));
      }
      // On error nothing is added; the next player state retries.
    } on Exception {
      // Levels could not be read; the next player state retries.
    } finally {
      _appending = false;
    }
  }

  /// A new round in [_shuffleMode], with the current levels (they may
  /// change while playing). In normal mode the levels are not read: every
  /// track counts as level 1.
  Future<List<Track>> _nextRound(
    List<Track> tracks, {
    String? avoidFirst,
  }) async {
    final levels = _shuffleMode == ShuffleMode.byLevels
        ? await _levels.watchLevels().first
        : const <String, int>{};
    return WeightedShuffle.generate(
      tracks,
      levels: levels,
      avoidFirst: avoidFirst,
      random: _random,
    );
  }

  Future<Result<void>> _run(Future<void> Function() action) async {
    try {
      await action();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }
}
