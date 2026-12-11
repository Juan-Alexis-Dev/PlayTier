import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/play_queue_repository.dart';
import '../../data/repositories/playback_repository.dart';
import '../../domain/models/play_queue.dart';
import '../../domain/models/result.dart';
import '../../shared/playback_error_message.dart';

/// State of the Queue sheet (FR-18): follows the play queue while the
/// sheet is open. Reading it costs no Spotify calls.
class QueueViewModel extends ChangeNotifier {
  QueueViewModel({required this._queue, required this._playback});

  final PlayQueueRepository _queue;
  final PlaybackRepository _playback;

  StreamSubscription<PlayQueue>? _subscription;
  PlayQueue _value = PlayQueue.empty;
  bool _jumping = false;
  bool _disposed = false;

  PlayQueue get queue => _value;

  /// True while a tapped track is starting.
  bool get jumping => _jumping;

  /// Tracks of the round can be tapped (FR-18.5).
  bool get canJump => _value.canJump && !_value.lost && !_jumping;

  /// Starts following the queue. Call once.
  void init() {
    _value = _queue.current;
    _subscription = _queue.watch().listen((queue) {
      _value = queue;
      _notify();
    });
  }

  /// Plays the track at [index] of the round. Returns an error message
  /// for the View, or null.
  Future<String?> playAt(int index) async {
    if (!canJump) return null;
    _jumping = true;
    _notify();
    final result = await _playback.jumpTo(index);
    _jumping = false;
    _notify();
    return switch (result) {
      Ok() => null,
      Error(:final error) => playbackErrorMessage(error),
    };
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
