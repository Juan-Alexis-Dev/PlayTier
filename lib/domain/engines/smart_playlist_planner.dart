import '../models/smart_rule.dart';
import '../models/track.dart';
import 'filter_engine.dart';

/// What one check of a smart playlist does (FR-17.2): the songs to add,
/// and up to when songs of the main playlist are now decided.
typedef SmartPlan = ({List<Track> toAdd, DateTime? checkedUpTo});

/// Decides which new songs of the main playlist join a smart playlist
/// (FR-17.2, FR-17.3). Pure Dart, no I/O.
abstract final class SmartPlaylistPlanner {
  /// A song whose artists still wait for genres is decided anyway after
  /// this long (a MusicBrainz lookup that keeps failing must not hold the
  /// playlist back forever).
  static const genreWait = Duration(days: 3);

  /// Plans one check of [rule] over [tracks] (the main playlist).
  ///
  /// Only songs added after [checkedSince] count (FR-17.3), oldest first.
  /// When the rule depends on genres and a song's artists are still in
  /// [pendingArtistIds] (genre enrichment has not reached them, FR-2.5),
  /// the check stops before that song: it and every later song wait for
  /// the next check, so nothing is decided without its genres and nothing
  /// is added twice. Songs added at the same moment are decided together.
  ///
  /// [SmartPlan.checkedUpTo] is the `addedAt` of the last decided song
  /// (Spotify's clock, not the device's), or null when nothing new was
  /// decided.
  static SmartPlan plan({
    required SmartRule rule,
    required List<Track> tracks,
    required DateTime? checkedSince,
    required DateTime now,
    Map<String, List<String>> genresByArtist = const {},
    Map<String, int> levels = const {},
    Set<String> pendingArtistIds = const {},
  }) {
    final since = checkedSince;
    final fresh = [
      for (final t in tracks)
        if (t.addedAt case final added?
            when since == null || added.isAfter(since))
          t,
    ]..sort((a, b) => a.addedAt!.compareTo(b.addedAt!));

    final needsGenres = usesGenres(rule);
    final decided = <Track>[];
    DateTime? checkedUpTo;
    var i = 0;
    while (i < fresh.length) {
      final moment = fresh[i].addedAt!;
      final group = <Track>[];
      while (i < fresh.length && fresh[i].addedAt == moment) {
        group.add(fresh[i++]);
      }
      final waiting =
          needsGenres &&
          now.difference(moment) < genreWait &&
          group.any((t) => t.artistIds.any(pendingArtistIds.contains));
      if (waiting) break;
      decided.addAll(group);
      checkedUpTo = moment;
    }

    final seen = <String>{};
    final toAdd = [
      for (final t in decided)
        if (matches(t, rule, genresByArtist: genresByArtist, levels: levels) &&
            seen.add(t.uri))
          t,
    ];
    return (toAdd: toAdd, checkedUpTo: checkedUpTo);
  }

  /// Whether [track] belongs to [rule]: its page (main, Liked, a genre or
  /// an artist), then its filters, as the playlist view shows them.
  static bool matches(
    Track track,
    SmartRule rule, {
    Map<String, List<String>> genresByArtist = const {},
    Map<String, int> levels = const {},
  }) {
    final source = rule.source;
    final inPage = switch (source) {
      SmartRule.main => true,
      SmartRule.liked => (levels[track.id] ?? 1) >= 2,
      _ when source.startsWith('genre:') => track.artistIds.any(
        (id) =>
            genresByArtist[id]?.contains(source.substring('genre:'.length)) ??
            false,
      ),
      _ when source.startsWith('artist:') => track.artistIds.contains(
        source.substring('artist:'.length),
      ),
      _ => false,
    };
    if (!inPage) return false;
    return FilterEngine.apply(
      [track],
      rule.criteria,
      genresByArtist: genresByArtist,
      levels: levels,
    ).isNotEmpty;
  }

  /// The rule needs genres: a genre page or a genre filter.
  static bool usesGenres(SmartRule rule) =>
      rule.source.startsWith('genre:') || rule.criteria.genres.isNotEmpty;
}
