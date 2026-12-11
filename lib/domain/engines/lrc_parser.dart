import '../models/lyrics.dart';

/// Parses LRC text (LRCLIB `syncedLyrics`) into [LyricLine]s (FR-13.3).
/// Pure Dart, no I/O.
///
/// Supported:
/// - `[mm:ss]`, `[mm:ss.x]`, `[mm:ss.xx]`, `[mm:ss.xxx]` (also `:` before
///   the fraction, and minutes above 99);
/// - several timestamps on one line (`[00:12.00][01:03.00]Chorus`);
/// - `[offset:±ms]`: a positive offset shows the lines earlier;
/// - word timestamps (`<00:12.50>`) are removed: highlight is per line.
///
/// Ignored: metadata tags (`[ar:...]`, `[ti:...]`, `[length:...]`) and
/// lines without a timestamp. Empty lines are kept (instrumental gaps).
abstract final class LrcParser {
  /// One timestamp at the start of a line: minutes, seconds, fraction.
  static final _timestamp = RegExp(r'^\[(\d+):(\d{1,2})(?:[.:](\d{1,3}))?\]');

  static final _offset = RegExp(
    r'^\[offset:\s*([+-]?\d+)\s*\]$',
    caseSensitive: false,
  );

  static final _wordTimestamp = RegExp(r'<\d+:\d{1,2}(?:[.:]\d{1,3})?>');

  /// Timed lines sorted by time (lines with the same time keep their
  /// order). Empty when [lrc] has no timed line.
  static List<LyricLine> parse(String lrc) {
    var offset = Duration.zero;
    final lines = <LyricLine>[];

    for (final raw in lrc.split(RegExp(r'\r\n|\r|\n'))) {
      var rest = raw.trim();

      final offsetMatch = _offset.firstMatch(rest);
      if (offsetMatch != null) {
        offset = Duration(milliseconds: int.parse(offsetMatch.group(1)!));
        continue;
      }

      final times = <Duration>[];
      for (
        var m = _timestamp.firstMatch(rest);
        m != null;
        m = _timestamp.firstMatch(rest)
      ) {
        times.add(_toDuration(m));
        rest = rest.substring(m.end);
      }
      if (times.isEmpty) continue;

      final text = rest
          .replaceAll(_wordTimestamp, '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      for (final time in times) {
        lines.add(LyricLine(time, text));
      }
    }

    if (offset != Duration.zero) {
      for (var i = 0; i < lines.length; i++) {
        final shifted = lines[i].time - offset;
        lines[i] = LyricLine(
          shifted < Duration.zero ? Duration.zero : shifted,
          lines[i].text,
        );
      }
    }

    // List.sort is not stable; the index keeps the file order on ties.
    final indexed = lines.indexed.toList()
      ..sort((a, b) {
        final byTime = a.$2.time.compareTo(b.$2.time);
        return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
      });
    return [for (final (_, line) in indexed) line];
  }

  /// `[01:02.5]` → 1 min 2.5 s. One fraction digit = tenths, two =
  /// hundredths, three = milliseconds.
  static Duration _toDuration(RegExpMatch m) {
    final fraction = m.group(3) ?? '';
    final millis = fraction.isEmpty ? 0 : int.parse(fraction.padRight(3, '0'));
    return Duration(
      minutes: int.parse(m.group(1)!),
      seconds: int.parse(m.group(2)!),
      milliseconds: millis,
    );
  }
}
