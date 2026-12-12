import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;

import '../../domain/engines/play_queue_codec.dart';
import '../../domain/engines/queue_locator.dart';
import '../../domain/models/play_queue.dart';
import '../../domain/models/playback_state.dart';
import '../../domain/models/queue_item.dart';
import '../../domain/models/track.dart';
import '../services/local/app_database.dart';

/// The play queue shown in the Queue sheet (FR-18).
///
/// `PlaybackRepository` tells it what PlayTier starts ([start]), each new
/// weighted round ([append]) and each "Add to queue" ([addQueued]). It
/// follows the player to know where playback is, so it uses **no Spotify
/// calls** (FR-18.3).
///
/// The round is saved in the `settings` table (JSON, [PlayQueueCodec]);
/// the position and the "Add to queue" tracks apart, on every change.
/// After a restart [load] reads them, and the first player state finds the
/// current track in the round again ([QueueLocator]), even if several
/// tracks played while the app was closed (FR-18.4).
///
/// Spotify always plays the "Add to queue" tracks before the next track
/// of the list. So when the round moves on (not "previous"), the ones
/// still listed already played (e.g. with the app closed) and are
/// dropped.
///
/// It listens to the player only while [_loggedIn] is true, like
/// `PlayerViewModel`: on desktop, listening starts the Spotify polling
/// (NFR-3). Logging out forgets the queue, so another account never sees
/// it. Without [_loggedIn] (tests) it always listens.
class PlayQueueRepository {
  PlayQueueRepository({
    required this._db,
    required this._states,
    this._loggedIn,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final Stream<PlaybackState?> _states;
  final ValueListenable<bool>? _loggedIn;
  final DateTime Function() _clock;

  static const _queueKey = 'play_queue';
  static const _cursorKey = 'play_queue_cursor';
  static const _queuedKey = 'play_queue_queued';

  /// After a start or a jump, states of another track are ignored for
  /// this long: desktop polls can still report the old track.
  static const startGrace = Duration(seconds: 12);

  /// "Add to queue" tracks remembered at most.
  static const maxQueued = 50;

  PlayQueue _queue = PlayQueue.empty;
  final _changes = StreamController<PlayQueue>.broadcast();
  StreamSubscription<PlaybackState?>? _subscription;
  PlaybackState? _lastState;

  /// Track that must play before the position follows the player again.
  ({int index, String uri, DateTime until})? _expected;

  /// "Add to queue" track playing now (the round waits meanwhile).
  String? _playingQueued;

  bool _wasLoggedIn = false;
  bool _loaded = false;

  /// The queue now.
  PlayQueue get current => _queue;

  /// The queue now, then every change.
  Stream<PlayQueue> watch() async* {
    yield _queue;
    yield* _changes.stream;
  }

  /// Reads the saved queue and starts following the player (once logged
  /// in). Call once.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final text = await _read(_queueKey);
      final saved = text == null ? null : PlayQueueCodec.decode(text);
      if (saved != null && !saved.isEmpty) {
        final cursor = int.tryParse(await _read(_cursorKey) ?? '') ?? 0;
        _queue = saved.copyWith(
          cursor: math.min(math.max(cursor, 0), saved.items.length - 1),
        );
      }
      final queued = await _read(_queuedKey);
      if (queued != null) {
        _queue = _queue.copyWith(queued: PlayQueueCodec.decodeQueued(queued));
      }
    } on Exception {
      // A broken saved queue only means starting with an empty one.
      _queue = PlayQueue.empty;
    }
    final loggedIn = _loggedIn;
    if (loggedIn == null) {
      _subscription = _states.listen(_onState);
    } else {
      loggedIn.addListener(_onLoginChanged);
      _onLoginChanged();
    }
  }

  void _onLoginChanged() {
    if (_loggedIn?.value ?? true) {
      _wasLoggedIn = true;
      _subscription ??= _states.listen(_onState);
      return;
    }
    unawaited(_subscription?.cancel());
    _subscription = null;
    _lastState = null;
    // Only a real logout, not the start of the app before login.
    if (_wasLoggedIn) {
      _wasLoggedIn = false;
      unawaited(clear(keepQueued: false));
    }
  }

  /// PlayTier started [tracks] (in this order) in [contextUri] from
  /// [index]. Tracks added with "Add to queue" stay: Spotify keeps them.
  /// [canJump]: see [PlayQueue.canJump]. [suggested]: Discover
  /// suggestions of the smart shuffle, by id, with their artist names
  /// (they are not in the library, FR-19.3).
  Future<void> start(
    List<Track> tracks, {
    required String contextUri,
    int index = 0,
    String? name,
    bool canJump = true,
    Map<String, String> suggested = const {},
  }) async {
    if (tracks.isEmpty) return clear();
    final items = await _items(tracks, suggested: suggested);
    final at = math.min(math.max(index, 0), items.length - 1);
    _playingQueued = null;
    _queue = PlayQueue(
      items: items,
      cursor: at,
      queued: _queue.queued,
      contextUri: contextUri,
      name: name,
      canJump: canJump,
    );
    _expect(at);
    _emit();
    await _saveQueue();
    await _saveCursor();
  }

  /// A new weighted round was written after the current one (FR-4.5).
  Future<void> append(
    List<Track> tracks, {
    Map<String, String> suggested = const {},
  }) async {
    if (tracks.isEmpty || _queue.isEmpty) return;
    final items = await _items(tracks, suggested: suggested);
    _queue = _queue.copyWith(items: [..._queue.items, ...items]);
    _emit();
    await _saveQueue();
  }

  /// [track] was added to Spotify's queue: it plays after the current one.
  Future<void> addQueued(Track track) async {
    final item = (await _items([track])).single;
    final queued = [..._queue.queued, item];
    _queue = _queue.copyWith(
      queued: queued.length > maxQueued
          ? queued.sublist(queued.length - maxQueued)
          : queued,
    );
    _emit();
    await _saveQueued();
  }

  /// Playback was moved to [index] of the round (FR-18.5): the position
  /// changes now, and states of other tracks are ignored until it plays.
  Future<void> jumpedTo(int index) async {
    if (index < 0 || index >= _queue.items.length) return;
    _playingQueued = null;
    _queue = _queue.copyWith(cursor: index, lost: false);
    _expect(index);
    _emit();
    await _saveCursor();
  }

  /// Forgets the queue (PlayTier does not know what plays next). The
  /// "Add to queue" tracks stay unless [keepQueued] is false.
  Future<void> clear({bool keepQueued = true}) async {
    _expected = null;
    _playingQueued = null;
    _queue = keepQueued ? PlayQueue(queued: _queue.queued) : PlayQueue.empty;
    _emit();
    try {
      await (_db.delete(_db.settings)..where(
            (s) => s.key.isIn([
              _queueKey,
              _cursorKey,
              if (!keepQueued) _queuedKey,
            ]),
          ))
          .go();
    } on Exception {
      // Saving is best effort; the queue in memory is already empty.
    }
  }

  /// Stops following the player.
  Future<void> dispose() async {
    _loggedIn?.removeListener(_onLoginChanged);
    await _subscription?.cancel();
    _subscription = null;
    await _changes.close();
  }

  void _onState(PlaybackState? state) {
    if (state == null) return;
    _lastState = state;
    final queue = _queue;
    if (queue.isEmpty && queue.queued.isEmpty) return;

    final expected = _expected;
    if (expected != null) {
      if (state.trackUri == expected.uri) {
        _expected = null;
        _moveTo(expected.index);
        return;
      }
      if (_clock().isBefore(expected.until)) return;
      _expected = null; // It never showed up: follow the player again.
    }

    if (state.trackUri == _playingQueued) return;
    if (!queue.isEmpty && !queue.lost && queue.current?.uri == state.trackUri) {
      return;
    }

    // An "Add to queue" track plays now: it and the ones before it leave
    // the list, and the round waits for it.
    final queuedIndex = queue.queued.indexWhere(
      (item) => item.uri == state.trackUri,
    );
    if (queuedIndex >= 0) {
      _playingQueued = state.trackUri;
      _queue = queue.copyWith(queued: queue.queued.sublist(queuedIndex + 1));
      _emit();
      unawaited(_saveQueued());
      return;
    }
    _playingQueued = null;
    if (queue.isEmpty) return;

    if (!_sameContext(state.contextUri, queue.contextUri)) {
      _setLost();
      return;
    }
    final index = QueueLocator.locate(
      [for (final item in queue.items) item.uri],
      state.trackUri,
      from: queue.cursor,
    );
    if (index == null) {
      _setLost();
      return;
    }
    // The round moved on (not "previous"): the "Add to queue" tracks
    // still listed already played, e.g. while the app was closed.
    if (!queue.lost &&
        queue.queued.isNotEmpty &&
        index != queue.cursor &&
        index != queue.cursor - 1) {
      _queue = _queue.copyWith(queued: const []);
      unawaited(_saveQueued());
    }
    _moveTo(index);
  }

  /// Desktop reports the context; Android does not (then any context is
  /// taken as the same and the track search decides).
  static bool _sameContext(String? playing, String? queue) {
    if (playing == null || queue == null) return true;
    return playing.split(':').last == queue.split(':').last;
  }

  void _moveTo(int index) {
    if (!_queue.lost && _queue.cursor == index) return;
    _queue = _queue.copyWith(cursor: index, lost: false);
    _emit();
    unawaited(_saveCursor());
  }

  void _setLost() {
    if (_queue.lost) return;
    _queue = _queue.copyWith(lost: true);
    _emit();
  }

  /// Waits for item [index] to play before following the player again,
  /// unless it already plays.
  void _expect(int index) {
    final uri = _queue.items[index].uri;
    _expected = _lastState?.trackUri == uri
        ? null
        : (index: index, uri: uri, until: _clock().add(startGrace));
  }

  void _emit() {
    if (!_changes.isClosed) _changes.add(_queue);
  }

  /// [tracks] with their artist names from the library (local, 0 calls).
  /// Artists that are not in the library are left out. [suggested] maps a
  /// suggested track's id to its artist names, already joined.
  Future<List<QueueItem>> _items(
    List<Track> tracks, {
    Map<String, String> suggested = const {},
  }) async {
    final names = await _artistNames({for (final t in tracks) ...t.artistIds});
    return [
      for (final t in tracks)
        QueueItem(
          id: t.id,
          uri: t.uri,
          name: t.name,
          artists:
              suggested[t.id] ??
              [for (final id in t.artistIds) ?names[id]].join(', '),
          duration: t.duration,
          coverUrl: t.coverUrl,
          suggested: suggested.containsKey(t.id),
        ),
    ];
  }

  /// Names of [ids] found in the library; empty on a database error (the
  /// queue then shows no artists, playback goes on).
  Future<Map<String, String>> _artistNames(Set<String> ids) async {
    if (ids.isEmpty) return const {};
    try {
      final rows = await (_db.select(
        _db.artists,
      )..where((a) => a.id.isIn(ids))).get();
      return {for (final row in rows) row.id: row.name};
    } on Exception {
      return const {};
    }
  }

  Future<void> _saveQueue() => _write(_queueKey, PlayQueueCodec.encode(_queue));

  Future<void> _saveCursor() => _write(_cursorKey, '${_queue.cursor}');

  Future<void> _saveQueued() =>
      _write(_queuedKey, PlayQueueCodec.encodeQueued(_queue.queued));

  Future<String?> _read(String key) async {
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  /// Saving is best effort: a failed write never stops playback.
  Future<void> _write(String key, String value) async {
    try {
      await _db
          .into(_db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(key: key, value: value),
          );
    } on Exception {
      // The queue in memory is still right; it is saved on the next change.
    }
  }
}
