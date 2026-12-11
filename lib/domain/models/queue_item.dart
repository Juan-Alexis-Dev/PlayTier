/// One track of the play queue (FR-18), with what the Queue sheet shows.
///
/// Immutable. Kept apart from `Track` because the queue is saved to disk
/// and shown after a restart, also for tracks that are not in the main
/// playlist (e.g. a Discover list), so it carries its own artist names.
class QueueItem {
  const QueueItem({
    required this.id,
    required this.uri,
    required this.name,
    required this.artists,
    required this.duration,
    this.coverUrl,
  });

  /// Spotify track id.
  final String id;

  /// Spotify URI (`spotify:track:<id>`).
  final String uri;

  final String name;

  /// Artist names already joined ("A, B"); empty when unknown.
  final String artists;

  final Duration duration;
  final String? coverUrl;

  QueueItem copyWith({
    String? id,
    String? uri,
    String? name,
    String? artists,
    Duration? duration,
    String? coverUrl,
  }) {
    return QueueItem(
      id: id ?? this.id,
      uri: uri ?? this.uri,
      name: name ?? this.name,
      artists: artists ?? this.artists,
      duration: duration ?? this.duration,
      coverUrl: coverUrl ?? this.coverUrl,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QueueItem &&
          other.id == id &&
          other.uri == uri &&
          other.name == name &&
          other.artists == artists &&
          other.duration == duration &&
          other.coverUrl == coverUrl;

  @override
  int get hashCode => Object.hash(id, uri, name, artists, duration, coverUrl);

  @override
  String toString() => 'QueueItem($name)';
}
