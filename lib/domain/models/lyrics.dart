/// One timed line of synced lyrics.
///
/// Immutable. [text] may be empty: LRC files use empty lines to mark an
/// instrumental gap, so the highlight leaves the previous line.
class LyricLine {
  const LyricLine(this.time, this.text);

  /// When the line starts, from the beginning of the track.
  final Duration time;
  final String text;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LyricLine && other.time == time && other.text == text;

  @override
  int get hashCode => Object.hash(time, text);

  @override
  String toString() => 'LyricLine($time, "$text")';
}

/// Lyrics of a track (FR-13): synced [lines] when the source has them
/// (FR-13.3), otherwise [plainText] without timing (FR-13.4).
///
/// Immutable. Tracks without any lyrics have no [Lyrics] at all (null).
class Lyrics {
  /// Synced lyrics. [lines] must be sorted by time (as `LrcParser` returns
  /// them) and not empty.
  const Lyrics.synced(this.lines) : plainText = null;

  /// Plain lyrics, no highlight.
  const Lyrics.plain(String this.plainText) : lines = const [];

  /// Timed lines, sorted by time; empty for plain lyrics.
  final List<LyricLine> lines;

  /// Text of plain lyrics; null for synced lyrics.
  final String? plainText;

  /// True when there are timed lines to highlight.
  bool get isSynced => lines.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Lyrics &&
          other.plainText == plainText &&
          _listEquals(other.lines, lines);

  @override
  int get hashCode => Object.hash(plainText, Object.hashAll(lines));

  @override
  String toString() => isSynced
      ? 'Lyrics.synced(${lines.length} lines)'
      : 'Lyrics.plain(${plainText?.length ?? 0} chars)';
}

bool _listEquals(List<LyricLine> a, List<LyricLine> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
