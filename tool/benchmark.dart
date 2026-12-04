// Measures the local engines with a 2,000-track library (NFR-2: < 200 ms).
//
// Run from the project root:
//   dart run tool/benchmark.dart              (JIT, like debug builds)
//   dart compile exe tool/benchmark.dart -o build/benchmark && build/benchmark
//                                             (AOT, like release builds)
//
// Exit code 1 if any scenario takes 200 ms or more.
import 'dart:io';
import 'dart:math';

import 'package:playtier/domain/engines/facet_counter.dart';
import 'package:playtier/domain/engines/filter_engine.dart';
import 'package:playtier/domain/engines/sort_engine.dart';
import 'package:playtier/domain/engines/weighted_shuffle.dart';
import 'package:playtier/domain/models/filter_criteria.dart';
import 'package:playtier/domain/models/sort_option.dart';
import 'package:playtier/domain/models/track.dart';

/// NFR-2 limit.
const limitMs = 200.0;

/// Size of the library in NFR-2.
const libraryTracks = 2000;

/// Synthetic main playlist, always the same for the same [seed]: some
/// artists and genres are much more common than others, like a real one.
class BenchmarkLibrary {
  BenchmarkLibrary({int size = libraryTracks, int seed = 42}) {
    final rng = Random(seed);
    const artistCount = 600;
    const albumCount = 500;
    const genreCount = 80;

    // Skewed pick: low indexes are much more common.
    int skewed(int count) => (count * pow(rng.nextDouble(), 2)).floor();

    for (var a = 0; a < artistCount; a++) {
      artistNames['ar$a'] = 'Artist ${String.fromCharCode(65 + a % 26)}$a';
      final genres = rng.nextInt(5); // 0–4 genres per artist
      genresByArtist['ar$a'] = [
        for (var g = 0; g < genres; g++) 'genre ${skewed(genreCount)}',
      ];
    }

    final start = DateTime(2015);
    for (var i = 0; i < size; i++) {
      final album = skewed(albumCount);
      tracks.add(
        Track(
          id: 't$i',
          uri: 'spotify:track:t$i',
          name: 'Track ${String.fromCharCode(97 + rng.nextInt(26))}$i',
          artistIds: [
            'ar${skewed(artistCount)}',
            if (rng.nextDouble() < 0.25) 'ar${rng.nextInt(artistCount)}',
          ],
          albumId: 'al$album',
          albumName: 'Album $album',
          duration: Duration(seconds: 120 + rng.nextInt(240)),
          releaseDate: '${1970 + rng.nextInt(56)}-01-01',
          addedAt: rng.nextDouble() < 0.02
              ? null
              : start.add(Duration(hours: rng.nextInt(24 * 365 * 11))),
        ),
      );
      // Most tracks keep level 1 (FR-3.1).
      final r = rng.nextDouble();
      levels['t$i'] = r < 0.6
          ? 1
          : r < 0.8
              ? 2
              : r < 0.9
                  ? 3
                  : r < 0.96
                      ? 4
                      : 5;
    }
  }

  final tracks = <Track>[];
  final artistNames = <String, String>{};
  final genresByArtist = <String, List<String>>{};
  final levels = <String, int>{};

  /// Every track at level 5: the longest possible shuffle round.
  Map<String, int> get allLevel5 => {for (final t in tracks) t.id: 5};
}

/// One measured operation.
typedef Scenario = ({String name, void Function() run});

/// Every engine call the app makes with the whole library (NFR-2).
List<Scenario> scenarios(BenchmarkLibrary lib) {
  final manyFilters = FilterCriteria(
    genres: {'genre 0', 'genre 1', 'genre 2'},
    artistIds: {for (var a = 0; a < 40; a++) 'ar$a'},
    levels: {1, 2, 3},
    yearFrom: 1990,
    yearTo: 2020,
    addedFrom: DateTime(2016),
  );
  final genresOnly = FilterCriteria(genres: {'genre 0', 'genre 5'});

  List<Track> sort(List<Track> tracks, SortField field) => SortEngine.sort(
        tracks,
        SortOption(field, SortDirection.ascending),
        artistNames: lib.artistNames,
        levels: lib.levels,
      );

  return [
    (
      name: 'Filter: 2 genres',
      run: () => FilterEngine.apply(
            lib.tracks,
            genresOnly,
            genresByArtist: lib.genresByArtist,
            levels: lib.levels,
          ),
    ),
    (
      name: 'Filter: every type',
      run: () => FilterEngine.apply(
            lib.tracks,
            manyFilters,
            genresByArtist: lib.genresByArtist,
            levels: lib.levels,
          ),
    ),
    for (final field in SortField.values)
      (name: 'Sort: ${field.name}', run: () => sort(lib.tracks, field)),
    (
      name: 'Filter + sort (playlist screen)',
      run: () => sort(
            FilterEngine.apply(
              lib.tracks,
              genresOnly,
              genresByArtist: lib.genresByArtist,
              levels: lib.levels,
            ),
            SortField.artist,
          ),
    ),
    (
      name: 'Facets: genres + artists + albums',
      run: () {
        FacetCounter.genres(lib.tracks, lib.genresByArtist);
        FacetCounter.artists(lib.tracks, artistNames: lib.artistNames);
        FacetCounter.albums(lib.tracks);
      },
    ),
    (
      name: 'Shuffle: real levels',
      run: () => WeightedShuffle.generate(lib.tracks, levels: lib.levels),
    ),
    (
      name: 'Shuffle: every track level 5',
      run: () => WeightedShuffle.generate(lib.tracks, levels: lib.allLevel5),
    ),
  ];
}

/// Times of one scenario, in milliseconds.
typedef Timing = ({double first, double median, double max});

/// Runs [run] once cold, then [warmUp] times untimed, then [runs] timed.
Timing measure(void Function() run, {int warmUp = 5, int runs = 20}) {
  double timeOnce() {
    final watch = Stopwatch()..start();
    run();
    return watch.elapsedMicroseconds / 1000;
  }

  final first = timeOnce();
  for (var i = 0; i < warmUp; i++) {
    run();
  }
  final times = [for (var i = 0; i < runs; i++) timeOnce()]..sort();
  return (first: first, median: times[times.length ~/ 2], max: times.last);
}

void main() {
  final lib = BenchmarkLibrary();
  stdout.writeln(
    'Library: ${lib.tracks.length} tracks, ${lib.artistNames.length} '
    'artists. Limit: ${limitMs.toStringAsFixed(0)} ms (NFR-2).\n',
  );
  stdout.writeln(
    '${'Scenario'.padRight(36)}${'first'.padLeft(9)}'
    '${'median'.padLeft(9)}${'max'.padLeft(9)}  result',
  );

  var failed = false;
  String ms(double value) => value.toStringAsFixed(1).padLeft(9);
  for (final s in scenarios(lib)) {
    final t = measure(s.run);
    // The first run counts too: in the app it is often the only one.
    final slow = t.first >= limitMs || t.max >= limitMs;
    failed |= slow;
    stdout.writeln(
      '${s.name.padRight(36)}${ms(t.first)}${ms(t.median)}${ms(t.max)}'
      '  ${slow ? 'SLOW' : 'OK'}',
    );
  }
  stdout.writeln('\nTimes in ms. first = cold run (no JIT warm-up).');
  if (failed) exitCode = 1;
}