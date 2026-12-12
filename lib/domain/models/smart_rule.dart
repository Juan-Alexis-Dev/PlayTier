import 'filter_criteria.dart';

/// What a smart playlist takes from the main playlist (FR-17.1): the view
/// it was created from ([source]) narrowed by the filters ([criteria]).
///
/// [source] uses the same keys as the saved sort order of a playlist view:
/// `main`, `liked`, `genre:<genre>` or `artist:<Spotify artist id>`. A
/// playlist made from another Spotify playlist has no rule: new tracks of
/// the main playlist cannot belong to it.
class SmartRule {
  const SmartRule({required this.source, required this.criteria});

  static const main = 'main';
  static const liked = 'liked';
  static String genre(String genre) => 'genre:$genre';
  static String artist(String artistId) => 'artist:$artistId';

  final String source;
  final FilterCriteria criteria;

  /// Whether [source] is one of the keys above.
  static bool isValidSource(String source) {
    if (source == main || source == liked) return true;
    for (final prefix in const ['genre:', 'artist:']) {
      if (source.startsWith(prefix) &&
          source.substring(prefix.length).trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SmartRule &&
          other.source == source &&
          other.criteria == criteria;

  @override
  int get hashCode => Object.hash(source, criteria);

  @override
  String toString() => 'SmartRule($source, $criteria)';
}

/// A permanent playlist with a rule (FR-17), as saved in the app.
typedef SmartPlaylist = ({
  String id,
  String name,
  SmartRule rule,

  /// Adds new matching songs (FR-17.5); off keeps the rule for later.
  bool autoUpdate,

  /// Songs added to the main playlist after this were not checked yet.
  DateTime? lastEvaluatedAt,
});
