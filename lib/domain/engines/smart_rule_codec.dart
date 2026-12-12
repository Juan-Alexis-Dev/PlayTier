import 'dart:convert';

import '../models/filter_criteria.dart';
import '../models/smart_rule.dart';

/// Reads and writes a [SmartRule] as JSON (FR-17.1, FR-17.6): in the
/// `criteria` column of `app_playlists` and in the levels file. Pure Dart.
///
/// ```json
/// {
///   "source": "genre:rock",
///   "genres": ["indie rock"],
///   "artists": ["0k17h0D3J5VfsdmQ1iZtE9"],
///   "albums": [],
///   "levels": [4, 5],
///   "yearFrom": 1990,
///   "yearTo": 1999,
///   "addedFrom": "2026-01-01T00:00:00.000",
///   "addedTo": null
/// }
/// ```
///
/// Empty filters and null bounds are left out when writing. Lists are
/// sorted, so the same rule always gives the same text.
abstract final class SmartRuleCodec {
  static Map<String, Object?> encode(SmartRule rule) {
    final c = rule.criteria;
    List<String> sorted(Set<String> values) => values.toList()..sort();
    return {
      'source': rule.source,
      if (c.genres.isNotEmpty) 'genres': sorted(c.genres),
      if (c.artistIds.isNotEmpty) 'artists': sorted(c.artistIds),
      if (c.albumIds.isNotEmpty) 'albums': sorted(c.albumIds),
      if (c.levels.isNotEmpty) 'levels': c.levels.toList()..sort(),
      'yearFrom': ?c.yearFrom,
      'yearTo': ?c.yearTo,
      if (c.addedFrom case final date?) 'addedFrom': date.toIso8601String(),
      if (c.addedTo case final date?) 'addedTo': date.toIso8601String(),
    };
  }

  /// The rule in [json] (decoded JSON), or null when it is not a valid
  /// rule.
  static SmartRule? decode(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final source = json['source'];
    if (source is! String || !SmartRule.isValidSource(source)) return null;

    final genres = _strings(json['genres']);
    final artists = _strings(json['artists']);
    final albums = _strings(json['albums']);
    final levels = _levels(json['levels']);
    final yearFrom = json['yearFrom'];
    final yearTo = json['yearTo'];
    final addedFrom = _date(json['addedFrom']);
    final addedTo = _date(json['addedTo']);
    if (genres == null ||
        artists == null ||
        albums == null ||
        levels == null ||
        (yearFrom != null && yearFrom is! int) ||
        (yearTo != null && yearTo is! int) ||
        (addedFrom == null && json['addedFrom'] != null) ||
        (addedTo == null && json['addedTo'] != null)) {
      return null;
    }
    final from = yearFrom as int?;
    final to = yearTo as int?;
    if (from != null && to != null && from > to) return null;
    if (addedFrom != null && addedTo != null && addedFrom.isAfter(addedTo)) {
      return null;
    }

    return SmartRule(
      source: source,
      criteria: FilterCriteria(
        genres: genres,
        artistIds: artists,
        albumIds: albums,
        levels: levels,
        yearFrom: from,
        yearTo: to,
        addedFrom: addedFrom,
        addedTo: addedTo,
      ),
    );
  }

  /// For the database column.
  static String toText(SmartRule rule) => jsonEncode(encode(rule));

  /// From the database column; null when empty or not valid.
  static SmartRule? fromText(String? text) {
    if (text == null || text.isEmpty) return null;
    try {
      return decode(jsonDecode(text));
    } on FormatException {
      return null;
    }
  }

  /// A list of non-empty strings; empty when missing, null when invalid.
  static Set<String>? _strings(Object? value) {
    if (value == null) return const {};
    if (value is! List) return null;
    final result = <String>{};
    for (final item in value) {
      if (item is! String || item.trim().isEmpty) return null;
      result.add(item);
    }
    return result;
  }

  static Set<int>? _levels(Object? value) {
    if (value == null) return const {};
    if (value is! List) return null;
    final result = <int>{};
    for (final item in value) {
      if (item is! int || item < 1 || item > 5) return null;
      result.add(item);
    }
    return result;
  }

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
}
