import 'queue_item.dart';

/// What PlayTier knows about the play order (FR-18): the round it wrote
/// (or the playlist it started), where playback is in it, and the tracks
/// added with "Add to queue" that have not played yet.
///
/// Immutable. Built from what the app itself started, so reading it costs
/// no Spotify calls.
class PlayQueue {
  const PlayQueue({
    this.items = const [],
    this.cursor = 0,
    this.queued = const [],
    this.contextUri,
    this.name,
    this.lost = false,
    this.canJump = true,
  });

  /// Nothing started from PlayTier yet.
  static const empty = PlayQueue();

  /// The round(s) in play order, as written to the playback playlist (or
  /// the playlist started with Play).
  final List<QueueItem> items;

  /// Index in [items] of the track playing now (or the last one known).
  final int cursor;

  /// Added with "Add to queue" and not played yet, oldest first. They play
  /// before the rest of [items].
  final List<QueueItem> queued;

  /// Spotify context being played (`spotify:playlist:<id>`).
  final String? contextUri;

  /// "Playing from" name, if the list had one.
  final String? name;

  /// The track playing now is not in [items] (something else was started
  /// from Spotify): the position is unknown.
  final bool lost;

  /// Positions in [items] are positions in [contextUri], so tapping a
  /// track can start the context there (FR-18.5). True for lists PlayTier
  /// writes to the playback playlist; false for a Spotify playlist played
  /// with Play, whose local, unplayable or repeated items are not in
  /// [items].
  final bool canJump;

  bool get isEmpty => items.isEmpty;

  /// The track at [cursor]; null when there is none or [lost].
  QueueItem? get current =>
      lost || cursor < 0 || cursor >= items.length ? null : items[cursor];

  /// Tracks of [items] after the current one; empty when [lost].
  List<QueueItem> get upNext =>
      lost || cursor + 1 >= items.length ? const [] : items.sublist(cursor + 1);

  PlayQueue copyWith({
    List<QueueItem>? items,
    int? cursor,
    List<QueueItem>? queued,
    String? contextUri,
    String? name,
    bool? lost,
    bool? canJump,
  }) {
    return PlayQueue(
      items: items ?? this.items,
      cursor: cursor ?? this.cursor,
      queued: queued ?? this.queued,
      contextUri: contextUri ?? this.contextUri,
      name: name ?? this.name,
      lost: lost ?? this.lost,
      canJump: canJump ?? this.canJump,
    );
  }

  @override
  String toString() =>
      'PlayQueue(${items.length} items, cursor: $cursor, '
      'queued: ${queued.length}, lost: $lost)';
}
