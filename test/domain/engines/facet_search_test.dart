import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/facet_counter.dart';
import 'package:playtier/domain/engines/facet_search.dart';

void main() {
  const genres = <FacetCount>[
    (value: 'pop', count: 40),
    (value: 'rock', count: 30),
    (value: 'k-pop', count: 12),
    (value: 'synth-pop', count: 5),
  ];

  List<String> values(List<FacetCount> facets) => [
    for (final f in facets) f.value,
  ];

  test('"pop" finds every genre that contains it, most frequent first', () {
    expect(values(FacetSearch.filter(genres, 'pop')), [
      'pop',
      'k-pop',
      'synth-pop',
    ]);
  });

  test('searches the label, not the id, ignoring case and accents', () {
    const artists = <FacetCount>[
      (value: 'id-sia', count: 3),
      (value: 'id-muse', count: 9),
    ];
    const names = {'id-sia': 'Sía', 'id-muse': 'Muse'};

    expect(
      values(FacetSearch.filter(artists, 'SIA', label: (id) => names[id]!)),
      ['id-sia'],
    );
    expect(
      FacetSearch.filter(artists, 'id-', label: (id) => names[id]!),
      isEmpty,
    );
  });

  test('an empty query keeps every value', () {
    expect(FacetSearch.filter(genres, '  '), genres);
  });

  test('2,000 values are searched in well under 50 ms (FR-5.7)', () {
    final many = [
      for (var i = 0; i < 2000; i++) (value: 'Artista número $i', count: i),
    ];
    final watch = Stopwatch()..start();
    final found = FacetSearch.filter(many, 'numero 19');
    watch.stop();

    expect(found, isNotEmpty);
    expect(watch.elapsedMilliseconds, lessThan(50));
  });
}
