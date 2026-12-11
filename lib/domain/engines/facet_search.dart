import 'facet_counter.dart';
import 'text_folder.dart';

/// Search in the filter values (FR-5.7): keeps the values whose label
/// contains the query, ignoring case and accents ("sia" → "Sía", "pop" →
/// "pop", "k-pop", "synth-pop"). Keeps their order (most frequent first).
/// Pure Dart, no I/O.
abstract final class FacetSearch {
  /// [facets] whose label matches [query]; all of them for an empty
  /// query. [label] turns a value (e.g. an artist id) into its name.
  static List<FacetCount> filter(
    List<FacetCount> facets,
    String query, {
    String Function(String value)? label,
  }) {
    final needle = TextFolder.fold(query.trim());
    if (needle.isEmpty) return facets;
    return [
      for (final facet in facets)
        if (TextFolder.fold(label?.call(facet.value) ?? facet.value)
            .contains(needle))
          facet,
    ];
  }
}
