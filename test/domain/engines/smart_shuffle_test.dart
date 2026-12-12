import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/smart_shuffle.dart';
import 'package:playtier/domain/models/track.dart';

Track t(String id) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
  artistIds: const ['a'],
  albumId: 'al',
  albumName: 'Album',
  duration: const Duration(minutes: 3),
);

void main() {
  final round = [for (var i = 1; i <= 10; i++) t('m$i')];
  final suggestions = [for (var i = 1; i <= 5; i++) t('s$i')];

  test('one suggestion after every 4 tracks (FR-19.1)', () {
    final mixed = SmartShuffle.mix(round, suggestions, random: Random(1));
    final ids = mixed.map((t) => t.id).toList();

    expect(ids.length, 12);
    expect(ids[4], startsWith('s'));
    expect(ids[9], startsWith('s'));
    expect(ids.where((id) => id.startsWith('m')), [
      for (final t in round) t.id,
    ]);
    expect(SmartShuffle.wanted(10), 2);
  });

  test('no suggestion twice in a round', () {
    final mixed = SmartShuffle.mix(
      [for (var i = 0; i < 40; i++) t('m$i')],
      suggestions,
      random: Random(2),
    );
    final picked = [
      for (final t in mixed)
        if (t.id.startsWith('s')) t.id,
    ];
    expect(picked.length, 5);
    expect(picked.toSet().length, 5);
  });

  test('without suggestions the round is unchanged', () {
    expect(SmartShuffle.mix(round, const []), round);
  });

  test('a suggestion already in the round is not added again', () {
    final mixed = SmartShuffle.mix(round, [t('m3')], random: Random(3));
    expect(mixed.length, round.length);
  });
}
