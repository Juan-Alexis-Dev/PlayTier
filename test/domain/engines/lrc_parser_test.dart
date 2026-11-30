import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/lrc_parser.dart';
import 'package:playtier/domain/models/lyrics.dart';

Duration ms(int value) => Duration(milliseconds: value);

void main() {
  test('parses timed lines in order', () {
    expect(
      LrcParser.parse('[00:01.00]First\n[00:04.50]Second\n[01:02.25]Third'),
      [
        LyricLine(ms(1000), 'First'),
        LyricLine(ms(4500), 'Second'),
        LyricLine(ms(62250), 'Third'),
      ],
    );
  });

  test('fraction of 0, 1, 2 or 3 digits', () {
    expect(
      LrcParser.parse('[00:01]a\n[00:02.5]b\n[00:03.05]c\n[00:04.123]d'),
      [
        LyricLine(ms(1000), 'a'),
        LyricLine(ms(2500), 'b'),
        LyricLine(ms(3050), 'c'),
        LyricLine(ms(4123), 'd'),
      ],
    );
  });

  test('accepts ":" before the fraction and minutes above 99', () {
    expect(LrcParser.parse('[00:01:50]a\n[100:00.00]b'), [
      LyricLine(ms(1500), 'a'),
      const LyricLine(Duration(minutes: 100), 'b'),
    ]);
  });

  test('several timestamps on one line give one line each, sorted', () {
    expect(LrcParser.parse('[00:10.00][00:30.00]Chorus\n[00:20.00]Verse'), [
      LyricLine(ms(10000), 'Chorus'),
      LyricLine(ms(20000), 'Verse'),
      LyricLine(ms(30000), 'Chorus'),
    ]);
  });

  test('unsorted input is sorted; ties keep the file order', () {
    expect(LrcParser.parse('[00:05.00]b\n[00:01.00]a\n[00:05.00]c'), [
      LyricLine(ms(1000), 'a'),
      LyricLine(ms(5000), 'b'),
      LyricLine(ms(5000), 'c'),
    ]);
  });

  test('ignores metadata, untimed lines and blank lines', () {
    const lrc = '[ar:Muse]\n[ti:Uprising]\n[length: 05:03]\n'
        'just text\n\n[00:01.00]Line';
    expect(LrcParser.parse(lrc), [LyricLine(ms(1000), 'Line')]);
  });

  test('keeps empty timed lines (instrumental gaps)', () {
    expect(LrcParser.parse('[00:01.00]Sing\n[00:05.00]\n[00:09.00]Again'), [
      LyricLine(ms(1000), 'Sing'),
      LyricLine(ms(5000), ''),
      LyricLine(ms(9000), 'Again'),
    ]);
  });

  test('handles CRLF and trims spaces', () {
    expect(LrcParser.parse('  [00:01.00]  Hello   world  \r\n[00:02.00]Bye\r'),
        [
          LyricLine(ms(1000), 'Hello world'),
          LyricLine(ms(2000), 'Bye'),
        ]);
  });

  test('removes word timestamps', () {
    expect(
      LrcParser.parse('[00:01.00]<00:01.00>Hello <00:01.50>world'),
      [LyricLine(ms(1000), 'Hello world')],
    );
  });

  test('positive offset shows lines earlier, never before 0', () {
    expect(LrcParser.parse('[offset:+500]\n[00:00.20]a\n[00:02.00]b'), [
      const LyricLine(Duration.zero, 'a'),
      LyricLine(ms(1500), 'b'),
    ]);
  });

  test('negative offset shows lines later', () {
    expect(LrcParser.parse('[00:02.00]a\n[offset:-250]'), [
      LyricLine(ms(2250), 'a'),
    ]);
  });

  test('no timed line gives an empty list', () {
    expect(LrcParser.parse(''), isEmpty);
    expect(LrcParser.parse('Plain lyrics\nwithout times'), isEmpty);
  });
}