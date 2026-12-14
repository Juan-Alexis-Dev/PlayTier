/// How Shuffle builds each round (FR-4.8). The order is the order of the
/// mode menu and of Home's buttons.
enum ShuffleMode {
  /// Every track once per round, whatever its like level.
  normal,

  /// A track appears as many times as its like level (FR-4.2).
  byLevels,

  /// Every track once per round, with about one Discover suggestion every
  /// `SmartShuffle.every` tracks (FR-19).
  smartSimple,

  /// By levels, with about one Discover suggestion every
  /// `SmartShuffle.every` tracks (FR-19, v1.3). Keeps the name `smart`,
  /// saved in settings since v1.3.
  smart;

  /// Adds Discover suggestions (FR-19).
  bool get isSmart => this == smartSimple || this == smart;

  /// A track's level is its number of plays per round (FR-4.2).
  bool get usesLevels => this == byLevels || this == smart;

  /// The same mode without suggestions: what plays without the
  /// ListenBrainz token (FR-19.4).
  ShuffleMode get withoutSuggestions => switch (this) {
    smartSimple => normal,
    smart => byLevels,
    _ => this,
  };
}
