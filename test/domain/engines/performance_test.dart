import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/weighted_shuffle.dart';

import '../../../tool/benchmark.dart';

/// NFR-2: filters, sorting, facets and shuffle take < 200 ms with 2,000
/// tracks. Same scenarios as `tool/benchmark.dart`; the median of a few
/// warm runs keeps the test stable on slow CI machines.
void main() {
  final lib = BenchmarkLibrary();

  for (final s in scenarios(lib)) {
    test('${s.name} < ${limitMs.toStringAsFixed(0)} ms', () {
      final t = measure(s.run, warmUp: 2, runs: 5);
      expect(t.median, lessThan(limitMs));
    });
  }

  test('every level-5 track keeps its 5 copies apart in a big round', () {
    final round = WeightedShuffle.generate(
      lib.tracks,
      levels: lib.allLevel5,
      random: Random(7),
    );

    expect(round, hasLength(lib.tracks.length * 5));
    for (var i = 1; i < round.length; i++) {
      expect(round[i].id, isNot(round[i - 1].id), reason: 'position $i');
    }
  });
}
