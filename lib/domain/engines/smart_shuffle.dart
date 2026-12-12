import 'dart:math';

import '../models/track.dart';

/// Mixes Discover suggestions into a shuffled round (FR-19.1). Pure Dart.
abstract final class SmartShuffle {
  /// One suggestion after every this many tracks of the round.
  static const every = 4;

  /// How many suggestions a round of [roundLength] tracks takes.
  static int wanted(int roundLength) => roundLength ~/ every;

  /// [round] with one of [suggestions] after every [every] tracks, picked
  /// at random without repeats. Suggestions in [round] already (saved to
  /// the main playlist meanwhile) are skipped. With fewer suggestions,
  /// fewer are mixed in; with none, [round] is returned as is.
  static List<Track> mix(
    List<Track> round,
    List<Track> suggestions, {
    Random? random,
  }) {
    final inRound = {for (final t in round) t.id};
    final pool = [
      for (final t in suggestions)
        if (!inRound.contains(t.id)) t,
    ]..shuffle(random ?? Random());
    if (pool.isEmpty) return round;

    final mixed = <Track>[];
    var next = 0;
    for (var i = 0; i < round.length; i++) {
      mixed.add(round[i]);
      if ((i + 1) % every == 0 && next < pool.length) {
        mixed.add(pool[next++]);
      }
    }
    return mixed;
  }
}
