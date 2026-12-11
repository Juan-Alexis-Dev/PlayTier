import '../models/lyrics.dart';

/// Finds the lyric line to highlight for a playback position (FR-13.3).
/// Pure Dart, no I/O.
abstract final class LyricsSync {
  /// Index of the current line in [lines]: the last one whose time is at
  /// or before [position]. Null before the first line or when [lines] is
  /// empty.
  ///
  /// [lines] must be sorted by time (as `LrcParser.parse` returns them).
  /// Binary search, so it is cheap to call on every position update.
  static int? currentLine(List<LyricLine> lines, Duration position) {
    var low = 0;
    var high = lines.length - 1;
    int? found;
    while (low <= high) {
      final mid = (low + high) ~/ 2;
      if (lines[mid].time <= position) {
        found = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return found;
  }
}
