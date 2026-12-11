import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/models/lyrics.dart';

void main() {
  const line = LyricLine(Duration(seconds: 1), 'Hello');

  test('LyricLine equality by time and text', () {
    expect(line, const LyricLine(Duration(seconds: 1), 'Hello'));
    expect(line == const LyricLine(Duration(seconds: 2), 'Hello'), isFalse);
    expect(
      line.hashCode,
      const LyricLine(Duration(seconds: 1), 'Hello').hashCode,
    );
  });

  test('synced lyrics', () {
    const lyrics = Lyrics.synced([line]);
    expect(lyrics.isSynced, isTrue);
    expect(lyrics.plainText, isNull);
    expect(lyrics, const Lyrics.synced([line]));
  });

  test('plain lyrics', () {
    const lyrics = Lyrics.plain('Hello\nworld');
    expect(lyrics.isSynced, isFalse);
    expect(lyrics.lines, isEmpty);
    expect(lyrics.plainText, 'Hello\nworld');
    expect(lyrics == const Lyrics.synced([line]), isFalse);
  });
}
