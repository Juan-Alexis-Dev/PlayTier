import 'dart:math';

import '../models/like_level.dart';
import '../models/track.dart';

/// Builds one weighted shuffle round (FR-4). Pure Dart, no I/O.
///
/// Rules:
/// - Each track appears as many times as its like level (FR-4.2).
///   Tracks missing from `levels` are level 1; values are clamped to 1–5.
/// - Copies of the same track always have at least one other track between
///   them, and are spread as evenly as possible over the round (FR-4.3).
/// - If that is impossible (e.g. a very short list), the extra copies of
///   the track with the most copies are dropped until it fits (FR-4.4).
/// - Duplicate tracks in the input (same id) are used once.
/// - [avoidFirst] (a track id, e.g. the last track of the previous round)
///   is not placed first, when its copies still fit (FR-4.5).
/// - Pass a seeded [Random] for repeatable results in tests.
///
/// Speed (NFR-2): the most overdue track comes from a priority queue, so a
/// round takes O(n log n) instead of O(n²) (2,000 tracks at level 5: a few
/// ms instead of ~100 ms on a laptop). A track can be "forced" only in the
/// last [_forcedZone] picks, so those use a full scan; the result is the
/// same as scanning every track on every pick.
abstract final class WeightedShuffle {
  /// A track must go now when `left == remaining - left + 1`, that is
  /// `remaining == 2 * left - 1`. With at most [LikeLevel.max] copies this
  /// can only happen while fewer than `2 * LikeLevel.max` picks are left.
  static const _forcedZone = 2 * LikeLevel.max;

  static List<Track> generate(
    List<Track> tracks, {
    Map<String, int> levels = const {},
    String? avoidFirst,
    Random? random,
  }) {
    final rng = random ?? Random();
    final unique = {for (final t in tracks) t.id: t}.values.toList();
    if (unique.isEmpty) return const [];

    final copies = [
      for (final t in unique)
        (levels[t.id] ?? LikeLevel.min).clamp(LikeLevel.min, LikeLevel.max),
    ];
    _dropImpossibleCopies(copies);

    final total = copies.fold(0, (sum, c) => sum + c);
    final slots = [
      for (var i = 0; i < unique.length; i++)
        _Slot(unique[i], copies[i], total, rng),
    ];

    final round = <Track>[];
    _Slot? last;
    if (avoidFirst != null) {
      final previous =
          slots.where((s) => s.track.id == avoidFirst).firstOrNull;
      // Only if its copies still fit with another track placed first.
      if (previous != null && previous.left <= total - previous.left) {
        last = previous;
      }
    }
    final queue = _SlotQueue()..addAll(slots);
    var remaining = total;
    while (remaining > 0) {
      final fromQueue =
          remaining >= _forcedZone ? queue.removeFirstExcept(last) : null;
      final next = fromQueue ?? _pickNext(slots, last, remaining);
      round.add(next.track);
      next.left--;
      remaining--;
      // Back in the queue with its new due position (later in the round).
      if (fromQueue != null && next.left > 0) queue.add(next);
      last = next;
    }
    return round;
  }

  /// Copies can be separated only if the largest count is at most the sum
  /// of all others plus one. At most one track can break that rule.
  static void _dropImpossibleCopies(List<int> copies) {
    var total = copies.fold(0, (sum, c) => sum + c);
    var maxIndex = 0;
    for (var i = 1; i < copies.length; i++) {
      if (copies[i] > copies[maxIndex]) maxIndex = i;
    }
    while (copies[maxIndex] > total - copies[maxIndex] + 1) {
      copies[maxIndex]--;
      total--;
    }
  }

  /// Picks the next track, never the same as [last].
  ///
  /// A track whose remaining copies only just fit (one other track between
  /// each) must go now, or the round could not be finished. Otherwise the
  /// track whose next copy is most overdue wins, which spreads copies out.
  static _Slot _pickNext(List<_Slot> slots, _Slot? last, int remaining) {
    _Slot? best;
    for (final slot in slots) {
      if (slot.left == 0 || identical(slot, last)) continue;
      if (slot.left == remaining - slot.left + 1) return slot;
      if (best == null || slot.isBefore(best)) best = slot;
    }
    return best!;
  }
}

/// Mutable bookkeeping for one track while a round is being built.
class _Slot {
  _Slot(this.track, this.copies, int total, Random rng)
      : left = copies,
        _gap = total / copies,
        _offset = rng.nextDouble(),
        _tieBreak = rng.nextDouble();

  final Track track;
  final int copies;
  int left;

  /// Ideal distance between copies: the round length divided by copies.
  final double _gap;

  /// Random start inside the first gap, so every round is different.
  final double _offset;
  final double _tieBreak;

  /// Ideal position of the next copy in the round.
  double get _due => (copies - left + _offset) * _gap;

  bool isBefore(_Slot other) {
    if (_due != other._due) return _due < other._due;
    return _tieBreak < other._tieBreak;
  }
}
/// Min-heap of slots ordered by [_Slot.isBefore] (the most overdue first).
class _SlotQueue {
  final _heap = <_Slot>[];

  void addAll(Iterable<_Slot> slots) => slots.forEach(add);

  void add(_Slot slot) {
    _heap.add(slot);
    var i = _heap.length - 1;
    while (i > 0) {
      final parent = (i - 1) >> 1;
      if (!_heap[i].isBefore(_heap[parent])) break;
      _swap(i, parent);
      i = parent;
    }
  }

  /// Removes and returns the most overdue slot that is not [excluded], or
  /// null when there is none (the caller then scans every slot).
  _Slot? removeFirstExcept(_Slot? excluded) {
    if (_heap.isEmpty) return null;
    final first = _removeFirst();
    if (!identical(first, excluded)) return first;
    if (_heap.isEmpty) {
      add(first);
      return null;
    }
    final second = _removeFirst();
    add(first);
    return second;
  }

  _Slot _removeFirst() {
    final first = _heap.first;
    final last = _heap.removeLast();
    if (_heap.isNotEmpty) {
      _heap[0] = last;
      var i = 0;
      while (true) {
        final left = 2 * i + 1;
        final right = left + 1;
        var smallest = i;
        if (left < _heap.length && _heap[left].isBefore(_heap[smallest])) {
          smallest = left;
        }
        if (right < _heap.length && _heap[right].isBefore(_heap[smallest])) {
          smallest = right;
        }
        if (smallest == i) break;
        _swap(i, smallest);
        i = smallest;
      }
    }
    return first;
  }

  void _swap(int a, int b) {
    final tmp = _heap[a];
    _heap[a] = _heap[b];
    _heap[b] = tmp;
  }
}