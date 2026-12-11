import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/lyrics_sync.dart';
import 'package:playtier/domain/models/lyrics.dart';

Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

final lines = [
  LyricLine(s(2), 'one'),
  LyricLine(s(5), 'two'),
  LyricLine(s(5), 'two bis'),
  LyricLine(s(9), ''),
  LyricLine(s(12), 'three'),
];

void main() {
  test('before the first line is null', () {
    expect(LyricsSync.currentLine(lines, Duration.zero), isNull);
    expect(LyricsSync.currentLine(lines, s(1.999)), isNull);
  });

  test('a line starts exactly at its time', () {
    expect(LyricsSync.currentLine(lines, s(2)), 0);
  });

  test('between two lines is the earlier one', () {
    expect(LyricsSync.currentLine(lines, s(4.9)), 0);
    expect(LyricsSync.currentLine(lines, s(10)), 3);
  });

  test('lines with the same time: the last of them', () {
    expect(LyricsSync.currentLine(lines, s(5)), 2);
    expect(LyricsSync.currentLine(lines, s(8)), 2);
  });

  test('after the last line stays on the last one', () {
    expect(LyricsSync.currentLine(lines, s(12)), 4);
    expect(LyricsSync.currentLine(lines, const Duration(hours: 1)), 4);
  });

  test('empty list is null', () {
    expect(LyricsSync.currentLine(const [], s(3)), isNull);
  });

  test('matches a linear scan for every position', () {
    for (var ms = 0; ms <= 14000; ms += 250) {
      final position = Duration(milliseconds: ms);
      final expected = lines.lastIndexWhere((l) => l.time <= position);
      expect(
        LyricsSync.currentLine(lines, position),
        expected == -1 ? null : expected,
        reason: 'at $position',
      );
    }
  });
}
