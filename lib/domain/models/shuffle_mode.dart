/// How Shuffle builds each round (FR-4.8).
enum ShuffleMode {
  /// Every track once per round, whatever its like level.
  normal,

  /// A track appears as many times as its like level (FR-4.2).
  byLevels,

  /// By levels, with about one Discover suggestion every
  /// `SmartShuffle.every` tracks (FR-19, v1.3).
  smart,
}
